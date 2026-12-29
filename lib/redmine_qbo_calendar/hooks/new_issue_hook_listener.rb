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

    # An appointment's New issue link (/issues/new?appointment_id=): the issue is linked to the appointment
    class NewIssueHookListener < Redmine::Hook::ViewListener

      render_on :view_issues_form_details_bottom, partial: 'customer_appointments/new_issue_appointment'

      # redmine_qbo's part of the issue page
      render_on :show_issue_view_right, partial: 'customer_appointments/issue_appointment'

      def controller_issues_new_after_save(context = {})
        issue = context[:issue]
        appointment = self.class.appointment_for(issue, context[:params], saved: true)
        AppointmentEstimateIssue.create!(customer_appointment: appointment, issue: issue) if appointment
      end

      # The appointment a new issue is being made from, for users who may view it
      def self.appointment_for(issue, params, saved: false)
        return if params[:appointment_id].blank? || (issue.persisted? && !saved)
        return unless User.current.allowed_to?(:view_customer_appointments, nil, global: true)

        appointment = CustomerAppointment.find_by(id: params[:appointment_id].to_s)
        appointment unless appointment&.call_out?
      end
    end
  end
end
