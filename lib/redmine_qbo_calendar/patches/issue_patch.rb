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
  module Patches
    module IssuePatch extend ActiveSupport::Concern

      prepended do
        # The appointment it was made from (deleting the issue removes the link)
        has_one :appointment_estimate_issue, dependent: :delete
        has_one :customer_appointment, through: :appointment_estimate_issue

        # However it's closed: its page, the right-click menu, bulk edit, the API...
        after_update :complete_appointments, if: :just_closed?
      end

      # What closing this issue did to its appointments, for the issue page's notice
      attr_reader :appointment_messages

      private

      def just_closed?
        saved_change_to_status_id? && closed? && !IssueStatus.find_by(id: status_id_before_last_save)&.is_closed?
      end

      # An appointment's last open issue was closed (see CustomerAppointment#issues): this issue's appointments, the one
      # it was made from and its estimate's, get the status in the plugin settings (e.g. Completed), if they're in one
      # of the statuses it moves them from. Ones that are over count too, since work often finishes late. A partial
      # estimate's appointment that hasn't started is a later visit, whose issues may not be made yet, so it's left
      # alone. Whoever closed the issue needn't be allowed to edit appointments.
      def complete_appointments
        @appointment_messages = nil
        made_from = appointment_estimate_issue&.customer_appointment_id
        return if estimate_id.blank? && made_from.nil?

        target = RedmineQboCalendar::AppointmentStatus.issues_closed
        return if target.nil?

        from = RedmineQboCalendar::AppointmentStatus.issues_closed_from - [target.key]
        mine = CustomerAppointment.where(id: made_from)
        mine = mine.or(CustomerAppointment.where(estimate_id: estimate_id)) if estimate_id.present?
        appointments = mine.where(status: from).order(:date).reject do |a|
          (a.partial_estimate? && a.start_date > User.current.today) || a.issues.open.exists?
        end
        @appointment_messages = target.apply_to(appointments, :issues_closed)
      end

    end
  end
end
