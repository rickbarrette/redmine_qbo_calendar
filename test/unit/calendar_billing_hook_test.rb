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

class CalendarBillingHookTest < ActiveSupport::TestCase
  include QboCalendarTestHelper

  def setup
    @hook = RedmineQboCalendar::Hooks::BillingHookListener.instance
    @estimate = create_estimate
    @appointment = create_appointment(date: Date.new(2026, 11, 27), duration: 2, estimate_id: @estimate.id,
                                      customer_id: 9501, estimated_hours: 12)
    User.current = User.find(2)
  end

  def teardown
    User.current = nil
  end

  def test_issues_created_from_an_appointment_get_its_details
    allow(:view_customer_appointments)
    defaults = @hook.qbo_billing_issue_defaults(params: { appointment_id: @appointment.id.to_s }, estimate: @estimate)
    assert_equal Date.new(2026, 11, 27), defaults[:start_date]
    assert_equal Date.new(2026, 11, 30), defaults[:due_date]
    assert_equal User.find(2), defaults[:assignee]
    assert_equal Project.find(1), defaults[:project]
    assert_equal "/customer_appointments/#{@appointment.id}", defaults[:return_path]
    assert_equal 'Lift kit install', defaults[:return_label]
    assert_match(/Estimate \{\{estimate\(1068\)\}\} for Appointment: Lift kit install/, defaults[:description])
  end

  def test_only_for_viewers_and_the_appointments_own_estimate
    params = { appointment_id: @appointment.id.to_s }
    assert_nil @hook.qbo_billing_issue_defaults(params: params, estimate: @estimate)
    allow(:view_customer_appointments)
    assert_nil @hook.qbo_billing_issue_defaults(params: params, estimate: create_estimate(id: 9502, doc_number: '1069'))
    assert_nil @hook.qbo_billing_issue_defaults(params: {}, estimate: @estimate)
    assert_nil @hook.qbo_billing_issue_defaults(params: { appointment_id: '424242' }, estimate: @estimate)
  end

  # redmine_qbo's parts sheet: SCHEDULED and the estimate's next appointment
  def test_parts_sheet_stamp_is_the_next_appointment
    allow(:view_customer_appointments)
    next_one = create_appointment(date: Date.new(2026, 12, 2), hour: 8, estimate_id: @estimate.id)
    later = create_appointment(date: Date.new(2026, 12, 9), estimate_id: @estimate.id)
    create_appointment(date: Date.new(2026, 12, 3), estimate_id: create_estimate(id: 9502, doc_number: '1069').id)

    travel_to(Time.zone.local(2026, 11, 30, 12)) do
      # Day 2 of the Friday appointment: still on
      assert_equal @appointment, RedmineQboCalendar::Hooks::BillingHookListener.next_appointment(@estimate.id)
    end
    travel_to(Time.zone.local(2026, 12, 1, 12)) do
      assert_equal 'SCHEDULED Wed Dec 2, 8:00 AM', @hook.qbo_parts_sheet_stamps(estimate_id: @estimate.id)
      # Cancelled ones don't count
      next_one.update_column(:status, 'Cancelled')
      assert_equal later, RedmineQboCalendar::Hooks::BillingHookListener.next_appointment(@estimate.id)
    end
    travel_to(Time.zone.local(2026, 12, 10, 12)) do
      assert_nil @hook.qbo_parts_sheet_stamps(estimate_id: @estimate.id)
    end
  end

  def test_parts_sheet_stamp_needs_view_appointments
    create_appointment(date: Date.new(2026, 12, 2), estimate_id: @estimate.id)
    travel_to(Time.zone.local(2026, 12, 1, 12)) do
      assert_nil @hook.qbo_parts_sheet_stamps(estimate_id: @estimate.id)
      allow(:view_customer_appointments)
      assert_match(/\ASCHEDULED/, @hook.qbo_parts_sheet_stamps(estimate_id: @estimate.id))
      assert_nil @hook.qbo_parts_sheet_stamps(estimate_id: nil)
    end
  end

  # The estimate page: upcoming appointments, else the last one
  def test_estimate_page_shows_its_appointments
    render = lambda do |id|
      Nokogiri::HTML5.fragment(ApplicationController.renderer.render(
        inline: '<%= call_hook(:view_qbo_estimate_header, estimate_id: id) %>', locals: { id: id }, layout: false
      )).css('.estimate-appointment')
    end
    assert_empty render.call(@estimate.id), 'needs View customer appointments'
    allow(:view_customer_appointments)
    second = create_appointment(date: Date.new(2026, 12, 2), hour: 8, estimate_id: @estimate.id)
    create_appointment(date: Date.new(2026, 12, 3), estimate_id: @estimate.id, status: 'Cancelled')

    shown = render.call(@estimate.id)
    assert_equal ["/customer_appointments/#{@appointment.id}", "/customer_appointments/#{second.id}"], shown.map { |a| a.at_css('a')['href'] }
    # Two working days: Friday and Monday
    assert_match(/Appointment: Fri 11\/27\/2026, 9:00 AM – Mon 11\/30\/2026/, shown.first.text)
    assert_match(/Wed 12\/02\/2026, 8:00 AM\s+Scheduled/, shown.last.text)

    travel_to(Time.zone.local(2026, 12, 20, 12)) do
      shown = render.call(@estimate.id)
      assert_equal 1, shown.size
      assert_includes shown.first['class'], 'past'
      assert_match(/12\/02\/2026/, shown.first.text)
    end
    assert_empty render.call(create_estimate(id: 9502, doc_number: '1069').id)
    assert_empty render.call(nil)
  end

  # ---- all of the estimate's parts received ----

  def received(all: true)
    @hook.qbo_estimate_part_received(estimate_id: @estimate.id.to_s, all_received: -> { @asked = true; all })
  end

  def test_parts_received_sets_the_status
    done = create_appointment(date: Date.new(2026, 12, 2), estimate_id: @estimate.id, status: 'In_Progress')
    past = create_appointment(date: Date.new(2026, 11, 5), estimate_id: @estimate.id)
    other = create_appointment(date: Date.new(2026, 12, 3), estimate_id: create_estimate(id: 9502, doc_number: '1069').id)
    with_calendar_settings('parts_received_status' => 'Ready') do
      assert_nil received(all: false)
      assert_equal 'Scheduled', @appointment.reload.status

      # The person ticking can't edit, or even view, appointments
      assert_nil received
      assert_equal 'Ready', @appointment.reload.status
      assert_equal User.find(2), @appointment.journals.last.user
      assert_equal %w[In_Progress Scheduled Scheduled], [done, past, other].map { |a| a.reload.status }

      # Nothing left to change: QuickBooks isn't read
      @asked = false
      assert_nil received
      assert_not @asked
    end
  end

  def test_parts_received_message_is_for_viewers
    allow(:view_customer_appointments)
    with_calendar_settings('parts_received_status' => 'Ready') do
      assert_equal ['All parts are received: the appointment on 11/27/2026 is now Ready.'], received
    end
  end

  def test_parts_received_from_the_chosen_statuses
    @appointment.update_column(:status, 'Checked_In')
    with_calendar_settings('parts_received_status' => 'Ready', 'parts_received_from' => ['Checked_In']) { received }
    assert_equal 'Ready', @appointment.reload.status
  end

  def test_parts_received_off_or_status_removed
    received
    with_calendar_settings('parts_received_status' => 'Gone') { received }
    assert_equal 'Scheduled', @appointment.reload.status
    assert_nil @asked
  end

  def test_create_issues_keeps_the_appointment
    assert_equal ['appointment_id'], @hook.qbo_billing_issue_carry_params
  end
end
