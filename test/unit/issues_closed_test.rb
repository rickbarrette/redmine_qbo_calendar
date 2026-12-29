#The MIT License (MIT)
#
#Copyright (c) 2026 rick barrette
#
#Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated documentation files (the "Software"), to deal in the Software without restriction, including without limitation the rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to permit persons to whom the Software is furnished to do so, subject to the following conditions:
#
#The above copyright notice and this permission notice shall be included in all copies or substantial portions of the Software.
#
#THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.

require File.expand_path('../test_helper', __dir__)

# Closing the last open issue on an estimate updates the estimate's appointments (IssuePatch)
class IssuesClosedTest < ActiveSupport::TestCase
  include QboCalendarTestHelper

  CLOSED = 5

  def setup
    @estimate = create_estimate
    @appointment = create_appointment(estimate_id: @estimate.id, status: 'In_Progress')
    @issues = [1, 2].map { |id| Issue.find(id) }
    Issue.where(id: [1, 2]).update_all(estimate_id: @estimate.id, status_id: 1)
    @issues.each(&:reload)
    User.current = User.find(2)
  end

  def teardown
    User.current = nil
  end

  def close(issue)
    issue.reload.init_journal(User.current)
    issue.status_id = CLOSED
    issue.save!
    issue
  end

  def close_all(settings = {})
    with_calendar_settings({ 'issues_closed_status' => 'Completed' }.merge(settings)) { @issues.map { |i| close(i) }.last }
  end

  def test_only_the_last_issue_changes_the_appointment
    other = create_appointment(estimate_id: create_estimate(id: 9502, doc_number: '1069').id)
    with_calendar_settings('issues_closed_status' => 'Completed') do
      close(@issues.first)
      assert_equal 'In_Progress', @appointment.reload.status
      # The person closing it can't edit, or even view, appointments
      assert_nil close(@issues.last).appointment_messages
    end
    assert_equal 'Completed', @appointment.reload.status
    assert_equal User.find(2), @appointment.journals.last.user
    assert_equal 'Scheduled', other.reload.status
  end

  def test_message_is_for_viewers
    allow(:view_customer_appointments)
    assert_equal ['All issues are completed: the appointment on 11/23/2026 is now Completed.'], close_all.appointment_messages
  end

  def test_past_appointments_change_but_not_cancelled_or_later_partial_ones
    past = create_appointment(date: Date.new(2026, 11, 5), estimate_id: @estimate.id, partial_estimate: true)
    cancelled = create_appointment(estimate_id: @estimate.id, status: 'Cancelled')
    later = create_appointment(date: Date.new(2026, 12, 2), estimate_id: @estimate.id, partial_estimate: true)
    close_all('issues_closed_from' => %w[Scheduled In_Progress Cancelled])
    assert_equal %w[Completed Completed Cancelled Scheduled], [@appointment, past, cancelled, later].map { |a| a.reload.status }
  end

  def test_only_from_the_chosen_statuses
    close_all('issues_closed_from' => ['Ready'])
    assert_equal 'In_Progress', @appointment.reload.status
  end

  def test_off_or_status_removed
    close_all('issues_closed_status' => '')
    Issue.where(id: [1, 2]).update_all(status_id: 1)
    close_all('issues_closed_status' => 'Gone')
    assert_equal 'In_Progress', @appointment.reload.status
  end

  def test_editing_a_closed_issue_changes_nothing
    close_all('issues_closed_status' => '')
    with_calendar_settings('issues_closed_status' => 'Completed') { @issues.last.reload.update!(subject: 'Still closed') }
    assert_equal 'In_Progress', @appointment.reload.status
  end

  def test_issues_made_from_an_appointment_without_an_estimate
    Issue.where(id: [1, 2]).update_all(estimate_id: nil)
    @appointment.update_columns(estimate_id: nil)
    @issues.each { |issue| AppointmentEstimateIssue.create!(customer_appointment: @appointment, issue: issue) }
    with_calendar_settings('issues_closed_status' => 'Completed') do
      close(@issues.first)
      assert_equal 'In_Progress', @appointment.reload.status
      close(@issues.last)
    end
    assert_equal 'Completed', @appointment.reload.status
  end

  # The appointment's own issue is still open when its estimate's are done
  def test_estimate_issues_and_made_issues_both_count
    Issue.where(id: 2).update_all(estimate_id: nil)
    AppointmentEstimateIssue.create!(customer_appointment: @appointment, issue: @issues.last)
    with_calendar_settings('issues_closed_status' => 'Completed') do
      close(@issues.first)
      assert_equal 'In_Progress', @appointment.reload.status
      close(@issues.last)
    end
    assert_equal 'Completed', @appointment.reload.status
  end

  def test_issues_without_an_estimate_are_ignored
    Issue.where(id: [1, 2]).update_all(estimate_id: nil)
    assert_nil close_all.appointment_messages
    assert_equal 'In_Progress', @appointment.reload.status
  end
end
