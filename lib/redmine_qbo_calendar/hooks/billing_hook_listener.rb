#The MIT License (MIT)
#
#Copyright (c) 2026 rick barrette
#
#Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated documentation files (the "Software"), to deal in the Software without restriction, including without limitation the rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to permit persons to whom the Software is furnished to do so, subject to the following conditions:
#
#The above copyright notice and this permission notice shall be included in all copies or substantial portions of the Software.
#
#THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.

module RedmineQboCalendar
  module Hooks

    # Hooks for redmine_qbo's billing
    class BillingHookListener < Redmine::Hook::Listener

      # "Create issues" opened from an appointment (?appointment_id=): the issues get the appointment's dates,
      # technician and project, and the page returns to the appointment (other plugins add their own fields)
      # Create issues keeps the appointment through its form (it's read again when the issues are created)
      def qbo_billing_issue_carry_params(_context = {})
        ['appointment_id']
      end

      # redmine_qbo's parts sheet: SCHEDULED and the estimate's next appointment (one still going today counts), so
      # whoever orders knows when the parts are needed. Cancelled appointments (statuses that don't count hours)
      # and call-outs are left out; nothing when there's none ahead.
      def qbo_parts_sheet_stamps(context = {})
        appointment = self.class.next_appointment(context[:estimate_id])
        return nil unless appointment

        I18n.t(:text_parts_sheet_scheduled, date: appointment.date.strftime('%a %b %-d, %-l:%M %p'))
      end

      # A part on the estimate was marked Received: once every part is, its upcoming appointments get the status in the
      # plugin settings (e.g. Ready), if they're still in one of the statuses it moves them from. Whoever ticked it
      # needn't be allowed to edit appointments; the appointment's history names them. Returns what was done, for the
      # users who may view appointments.
      def qbo_estimate_part_received(context = {})
        target = AppointmentStatus.parts_received
        return nil unless target

        from = AppointmentStatus.parts_received_from - [target.key]
        appointments = self.class.not_over(CustomerAppointment.where(estimate_id: context[:estimate_id], status: from))
        # Reads the estimate from QuickBooks: only asked when there's an appointment to change
        return nil if appointments.empty? || !context[:all_received].call

        messages = appointments.map do |appointment|
          date = I18n.l(appointment.start_date)
          if appointment.update(status: target.key)
            I18n.t(:notice_parts_received_appointment, date: date, status: target.name)
          else
            Rails.logger.warn "[redmine_qbo_calendar] Appointment #{appointment.id} not set to #{target.key}: " \
                              "#{appointment.errors.full_messages.join(', ')}"
            I18n.t(:warning_parts_received_appointment, date: date, status: target.name,
                                                        error: appointment.errors.full_messages.join(', '))
          end
        end
        messages if User.current.allowed_to?(:view_customer_appointments, nil, global: true)
      end

      def self.next_appointment(estimate_id, today: User.current.today)
        upcoming_appointments(estimate_id, today: today).first
      end

      # The estimate's appointments that aren't over yet (nor cancelled), soonest first
      def self.upcoming_appointments(estimate_id, today: User.current.today)
        not_over(appointments_for(estimate_id), today: today)
      end

      # Those of the appointments that aren't over yet (nor cancelled), soonest first
      def self.not_over(appointments, today: User.current.today)
        # A job runs at most a few weeks: look back far enough to find one that started earlier and is still on
        appointments.where('date >= ?', today - 60).order(:date)
                    .select { |a| a.counts_toward_hours? && a.due_date && a.due_date >= today }
      end

      # For the estimate page: the upcoming ones, or when there are none the last one it had
      def self.estimate_page_appointments(estimate_id)
        upcoming_appointments(estimate_id).presence ||
          [appointments_for(estimate_id).order(date: :desc).detect(&:counts_toward_hours?)].compact
      end

      # An estimate's appointments, for users who may view appointments
      def self.appointments_for(estimate_id)
        return CustomerAppointment.none if estimate_id.blank?

        CustomerAppointment.visible.where(estimate_id: estimate_id)
      end

      def qbo_billing_issue_defaults(context = {})
        appointment_id = context.dig(:params, :appointment_id)
        return nil if appointment_id.blank?
        return nil unless User.current.allowed_to?(:view_customer_appointments, nil, global: true)

        appointment = CustomerAppointment.find_by(id: appointment_id)
        estimate = context[:estimate]
        return nil unless appointment && estimate && appointment.estimate_id.to_s == estimate.id.to_s

        {
          start_date: appointment.start_date,
          due_date: appointment.due_date,
          assignee: appointment.user,
          project: appointment.project,
          description: "The purpose of this work is to bill the time spent on this issue for Estimate {{estimate(#{estimate.doc_number})}} " \
                       "for Appointment: #{appointment.subject}",
          return_path: Rails.application.routes.url_helpers.customer_appointment_path(appointment),
          return_label: appointment.subject
        }
      end

    end
  end
end
