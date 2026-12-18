# The MIT License (MIT)
#
# Copyright (c) 2026 rick barrette
#
# Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated documentation files (the "Software"), to deal in the Software without restriction, including without limitation the rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to permit persons to whom the Software is furnished to do so, subject to the following conditions:
#
# The above copyright notice and this permission notice shall be included in all copies or substantial portions of the Software.
#
# THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.
require File.expand_path('../test_helper', __dir__)

class AppointmentJournalTest < ActiveSupport::TestCase
  include QboCalendarTestHelper

  def setup
    User.current = User.find(2)
  end

  def teardown
    User.current = nil
  end

  def test_the_person_adding_it_is_its_author
    appointment = create_appointment
    assert_equal User.find(2), appointment.author
    assert_equal NOW.to_i, appointment.created_on.to_i

    User.current = nil
    assert_nil create_appointment(hour: 13).author
  end

  def test_a_change_is_kept_with_who_made_it
    customer = create_customer
    appointment = create_appointment(customer_id: customer.id)
    assert_empty appointment.journals

    User.current = User.find(3)
    before = appointment.date
    appointment.update!(status: 'Ready', estimated_hours: 6, date: before + 1.hour, partial_estimate: true)
    journal = appointment.journals.reload.last
    assert_equal User.find(3), journal.user
    details = journal.details.to_h { |d| [d.prop_key, [d.old_value, d.value]] }
    # Times in ISO 8601 (UTC), booleans as 1 and 0
    assert_equal({ 'status' => %w[Scheduled Ready], 'estimated_hours' => %w[4 6],
                   'date' => [before.utc.iso8601, (before + 1.hour).utc.iso8601], 'partial_estimate' => %w[0 1] },
                 details)
  end

  def test_a_save_that_changes_nothing_keeps_nothing
    appointment = create_appointment(description: nil)
    appointment.update!(subject: appointment.subject, description: '')
    assert_empty appointment.journals.reload
  end

  def test_its_history_goes_with_it
    appointment = create_appointment
    appointment.update!(status: 'Ready')
    assert_difference -> { AppointmentJournal.count } => -1, -> { AppointmentJournalDetail.count } => -1 do
      appointment.destroy
    end
  end

  def test_a_deleted_users_appointments_and_changes_stay_as_anonymous
    user = User.generate!
    User.current = user
    appointment = create_appointment
    appointment.update!(status: 'Ready')
    User.current = nil
    user.destroy
    assert_equal User.anonymous.id, appointment.reload.author_id
    assert_equal User.anonymous.id, appointment.journals.first.user_id
  end
end
