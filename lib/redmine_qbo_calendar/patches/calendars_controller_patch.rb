# The MIT License (MIT)
#
# Copyright (c) 2026 rick barrette
#
# Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated documentation files (the "Software"), to deal in the Software without restriction, including without limitation the rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to permit persons to whom the Software is furnished to do so, subject to the following conditions:
#
# The above copyright notice and this permission notice shall be included in all copies or substantial portions of the Software.
#
# THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.

module RedmineQboCalendar
  module Patches
    module CalendarsControllerPatch

      def show
        # 1. Update or retrieve saved month/year from session before super runs
        if params[:year].present? && params[:month].present?
          session[:qbo_calendar_year]  = params[:year].to_i
          session[:qbo_calendar_month] = params[:month].to_i
        elsif session[:qbo_calendar_year].present? && session[:qbo_calendar_month].present?
          params[:year]  ||= session[:qbo_calendar_year]
          params[:month] ||= session[:qbo_calendar_month]
        end

        # The "Hide past weeks" and "Show customer appointments only" toggles are each user's own setting,
        # kept in their preferences (the session for anonymous users), so they stick across logins,
        # browsers and month links (which don't carry them)
        CALENDAR_TOGGLES.each do |name, default|
          if params.key?(name)
            save_calendar_toggle(name, params[name] == '1')
          else
            params[name] = calendar_toggle(name, default) ? '1' : '0'
          end
        end

        # 2. The view: Redmine's month, or whole weeks (Week, 4 weeks). Redmine's show only does months.
        @calendar_view = chosen_calendar_view
        weeks = CALENDAR_VIEWS[@calendar_view]
        weeks ? load_weeks_calendar(weeks) : super

        return unless @calendar

        # Grab whatever Redmine already loaded
        events = @calendar.instance_variable_get(:@events).dup

        # Issues that start before the days shown and end after them don't show on any, but their hours count
        if @query&.valid?
          events.concat(@query.issues(conditions: ['start_date < ? AND due_date > ?', @calendar.startdt, @calendar.enddt]))
        end

        # Only users with "View customer appointments" see appointments on the calendar
        appointments = CustomerAppointment.visible(User.current).includes(*CustomerAppointment.list_includes(:project, :estimate))

        # Only load appointments that can appear in the displayed range
        appointments = appointments.around(@calendar.startdt, @calendar.enddt)

        # The calendar's filters that mean something for appointments (assignee, customer, project) narrow
        # them too; the issue-only ones (status, tracker...) leave them alone
        if @query&.valid?
          filter = RedmineQboCalendar::AppointmentFilter.new(@query)
          appointments = filter.apply(appointments)
          @qbo_calendar_appointment_filters = filter.applied_fields.map { |field| @query.available_filters[field]&.[](:name) || field }
        end
        appointments = appointments.to_a

        # Holidays are read once for the page. Each appointment works out its working days now, with them,
        # so Redmine's event maps (which ask each appointment for its due date) and the view reuse them
        @qbo_calendar_holidays = Holiday.all.to_a
        appointments.each { |appointment| appointment.working_days(holidays: @qbo_calendar_holidays) }

        # Hand the list to the calendar view directly, so appointments that span the whole
        # displayed range (neither starting nor ending in it) still render
        @qbo_calendar_appointments = appointments

        events.concat(appointments)

        # Rebuild Redmine's internal event maps
        @calendar.events = events

        render action: 'show', layout: false if request.xhr? && !performed?
      end

      # The calendar's views => how many weeks they show (nil: Redmine's month)
      CALENDAR_VIEWS = { 'week' => 1, '4weeks' => 4, 'month' => nil }.freeze

      # Toggle => its value until the user changes it: customer appointments only, past weeks shown
      CALENDAR_TOGGLES = { 'only_appointments' => true, 'hide_past_weeks' => false }.freeze

      private

      # The view asked for, else the user's last one. A link to a month (year and month, no view) shows the month.
      def chosen_calendar_view
        view = params[:calendar_view].to_s
        if CALENDAR_VIEWS.key?(view)
          save_calendar_preference('view', view)
          return view
        end
        return 'month' if request.query_parameters.key?(:year) && request.query_parameters.key?(:month)

        stored = calendar_preference('view')
        CALENDAR_VIEWS.key?(stored) ? stored : 'month'
      end

      # What Redmine's show does for a month, for whole weeks from the one params[:start] is in
      def load_weeks_calendar(weeks)
        date = weeks_calendar_start
        @year = date.year
        @month = date.month
        @calendar = RedmineQboCalendar::WeeksCalendar.new(date, current_language, weeks)
        retrieve_query
        @query.group_by = nil
        @query.sort_criteria = nil
        return unless @query.valid?

        first, last = @calendar.startdt, @calendar.enddt
        @calendar.events =
          @query.issues(include: [:tracker, :assigned_to, :priority],
                        conditions: ['((start_date BETWEEN ? AND ?) OR (due_date BETWEEN ? AND ?))', first, last, first, last]) +
          @query.versions(conditions: ['effective_date BETWEEN ? AND ?', first, last])
      end

      # The day asked for, else the last one asked for today (so coming back from an appointment keeps the
      # place, but tomorrow starts from the new week), else today
      def weeks_calendar_start
        today = User.current.today
        date = begin
          Date.parse(params[:start].to_s)
        rescue Date::Error
          nil
        end
        if date && date.year.between?(1900, 2200)
          session[:qbo_calendar_start] = { 'date' => date.to_s, 'set_on' => today.to_s }
          return date
        end

        saved = session[:qbo_calendar_start]
        saved.is_a?(Hash) && saved['set_on'] == today.to_s ? Date.parse(saved['date']) : today
      end

      def calendar_toggle(name, default)
        stored = calendar_preference(name)
        stored.nil? ? default : ActiveModel::Type::Boolean.new.cast(stored)
      end

      def save_calendar_toggle(name, value)
        save_calendar_preference(name, value ? '1' : '0')
      end

      # Each user's own calendar settings: their preferences, or the session for anonymous users
      def calendar_preference(name)
        key = :"qbo_calendar_#{name}"
        User.current.logged? ? User.current.pref[key] : session[key]
      end

      def save_calendar_preference(name, value)
        key = :"qbo_calendar_#{name}"
        if User.current.logged?
          pref = User.current.pref
          return if pref[key] == value

          pref[key] = value
          pref.save
        else
          session[key] = value
        end
      end

    end
  end
end
