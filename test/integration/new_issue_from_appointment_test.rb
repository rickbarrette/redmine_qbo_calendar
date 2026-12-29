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

# Issues made with an appointment's New issue link are linked to it (NewIssueHookListener)
class NewIssueFromAppointmentTest < Redmine::IntegrationTest
  include QboCalendarTestHelper

  def setup
    @appointment = create_appointment(customer_id: create_customer.id)
    login(:view_customer_appointments, :add_customer_appointments)
  end

  def login(*permissions)
    allow(*permissions)
    reset!
    log_user('jsmith', 'jsmith')
  end

  def issue_params(extra = {})
    { appointment_id: @appointment.id,
      issue: { project_id: 1, tracker_id: 1, priority_id: 5, subject: 'Leak check', customer_id: 9501 }.merge(extra) }
  end

  def create_issue(params = issue_params)
    assert_difference('Issue.count') { post '/issues', params: params }
    Issue.order(:id).last
  end

  def test_from_the_link_to_the_linked_issue
    get "/customer_appointments/#{@appointment.id}"
    link = css_select('a[href^="/issues/new"]').first['href']
    assert_includes link, "appointment_id=#{@appointment.id}"

    get link
    assert_response :success
    assert_select '#issue-form input[type=hidden][name=appointment_id][value=?]', @appointment.id.to_s, 1
    assert_select '#issue-form a[href=?]', "/customer_appointments/#{@appointment.id}"

    # Changing the tracker or project redraws the form
    post '/issues/new.js', params: issue_params, xhr: true
    assert_response :success
    assert_includes response.body, 'appointment_id'

    # So does a mistake
    assert_no_difference('Issue.count') { post '/issues', params: issue_params(subject: '') }
    assert_select '#issue-form input[name=appointment_id]', 1

    issue = create_issue
    assert_equal @appointment, issue.customer_appointment
    get "/customer_appointments/#{@appointment.id}"
    assert_select 'a[href=?]', "/issues/#{issue.id}"
    get "/issues/#{issue.id}"
    assert_select '.customer_appointment a[href=?]', "/customer_appointments/#{@appointment.id}"
  end

  def test_the_appointment_is_for_viewers
    issue = create_issue
    login
    get "/issues/#{issue.id}"
    assert_response :success
    assert_select '.customer_appointment', 0
    get '/issues/new', params: { appointment_id: @appointment.id }
    assert_select 'input[name=appointment_id]', 0
    assert_nil create_issue.customer_appointment
  end

  def test_other_new_issues_are_not_linked
    call_out = create_call_out
    [nil, 424242, call_out.id].each do |id|
      assert_nil create_issue(issue_params.merge(appointment_id: id)).customer_appointment
    end
    get '/issues/new'
    assert_select 'input[name=appointment_id]', 0
  end
end
