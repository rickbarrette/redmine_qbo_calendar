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

class AppointmentCustomFieldTest < ActiveSupport::TestCase
  include QboCalendarTestHelper

  def setup
    User.current = User.find(2)
    @bay = CustomerAppointmentCustomField.create!(name: 'Bay', field_format: 'list', possible_values: %w[1 2 3],
                                                  is_required: true)
    @extras = CustomerAppointmentCustomField.create!(name: 'Extras', field_format: 'list', multiple: true,
                                                     possible_values: ['Wash', 'Alignment', 'Photos'])
  end

  def teardown
    User.current = nil
  end

  def test_appointments_have_the_fields_and_call_outs_dont
    appointment = create_appointment(custom_field_values: { @bay.id.to_s => '2' })
    assert_equal '2', appointment.reload.custom_field_value(@bay)
    assert_equal [@bay, @extras], appointment.available_custom_fields

    # A required field never stops a call-out
    call_out = create_call_out
    assert_empty call_out.available_custom_fields
  end

  def test_a_required_field_is_checked_when_set_but_not_on_a_status_change
    appointment = CustomerAppointment.new(subject: 'Brakes', date: MONDAY.in_time_zone.change(hour: 9), duration: 1)
    assert_not appointment.save
    assert_includes appointment.errors.full_messages, 'Bay cannot be blank'

    # Added before the field was required: a status change still saves
    old = create_appointment(custom_field_values: { @bay.id.to_s => '1' })
    CustomValue.where(customized: old).delete_all
    old = CustomerAppointment.find(old.id)
    assert old.update(status: 'Ready')
  end

  def test_custom_field_changes_are_in_the_history
    appointment = create_appointment(custom_field_values: { @bay.id.to_s => '1' })
    appointment = CustomerAppointment.find(appointment.id)
    appointment.update!(status: 'Ready', custom_field_values: { @bay.id.to_s => '3', @extras.id.to_s => %w[Wash Photos] })
    details = appointment.journals.reload.last.details.to_h { |d| [d.prop_key, [d.old_value, d.value]] }
    assert_equal({ 'status' => %w[Scheduled Ready], "cf_#{@bay.id}" => %w[1 3], "cf_#{@extras.id}" => [nil, "Photos\nWash"] },
                 details)
  end

  def test_the_type_is_offered_in_the_admin
    assert_kind_of CustomerAppointmentCustomField, CustomField.new_subclass_instance('CustomerAppointmentCustomField')
    assert CustomFieldsHelper::CUSTOM_FIELDS_TABS.one? { |tab| tab[:name] == 'CustomerAppointmentCustomField' }
  end
end
