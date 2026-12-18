# The MIT License (MIT)
#
# Copyright (c) 2026 rick barrette
#
# Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated documentation files (the "Software"), to deal in the Software without restriction, including without limitation the rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to permit persons to whom the Software is furnished to do so, subject to the following conditions:
#
# The above copyright notice and this permission notice shall be included in all copies or substantial portions of the Software.
#
# THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.
# An appointment's history, worded like an issue's: "Status changed from Scheduled to Ready", with Redmine's own
# phrases (text_journal_*). Records are kept by id and named when shown, so a renamed customer shows its new name.
module AppointmentJournalsHelper
  # The appointment's own fields; other plugins' columns use field_<name> (e.g. field_vehicle), or the column name
  APPOINTMENT_FIELD_LABELS = {
    'subject' => :field_subject,
    'description' => :field_description,
    'date' => :label_date,
    'duration' => :label_duration,
    'estimated_hours' => :field_estimated_hours,
    'event_type' => :field_type,
    'status' => :field_status,
    'user_id' => :label_technician,
    'customer_id' => :label_customer,
    'estimate_id' => :label_estimate,
    'partial_estimate' => :label_partial_estimate
  }.freeze

  # The history's lines for one journal, as HTML
  def appointment_journal_lines(journal, appointment)
    journal.details.map { |detail| appointment_journal_line(detail, appointment) }
  end

  def appointment_journal_line(detail, appointment)
    field = appointment_journal_custom_field(detail.prop_key)
    label = content_tag(:strong, field ? field.name : appointment_journal_label(detail.prop_key, appointment))
    # The description (and long text custom fields) are long: just that it changed, like an issue's (without the diff)
    if detail.prop_key == 'description' || field&.field_format == 'text'
      return l(:text_journal_changed_no_detail, label: label).html_safe
    end

    old_value = appointment_journal_value(detail.prop_key, detail.old_value, field)
    value = appointment_journal_value(detail.prop_key, detail.value, field)
    old_value = content_tag(:i, old_value) if old_value.present?
    value = content_tag(:i, value) if value.present?

    if old_value.present? && value.present?
      l(:text_journal_changed, label: label, old: old_value, new: value).html_safe
    elsif value.present?
      l(:text_journal_set_to, label: label, value: value).html_safe
    else
      l(:text_journal_deleted, label: label, old: old_value).html_safe
    end
  end

  # The custom field a cf_<id> detail is about; a deleted one shows as "Custom field #id"
  def appointment_journal_custom_field(key)
    return nil unless key.start_with?('cf_')

    @appointment_journal_custom_fields ||= {}
    id = key.delete_prefix('cf_').to_i
    @appointment_journal_custom_fields[id] ||=
      CustomField.find_by(id: id) || CustomerAppointmentCustomField.new(name: "#{l(:label_custom_field)} ##{id}")
  end

  def appointment_journal_label(key, appointment)
    # A call-out's user is the employee who's off, not a technician
    return l(:label_employee) if key == 'user_id' && appointment.call_out?

    label = APPOINTMENT_FIELD_LABELS[key]
    return l(label) if label

    name = key.delete_suffix('_id')
    l("field_#{name}", default: name.humanize)
  end

  # A kept value, readable; nil when there's none
  def appointment_journal_value(key, value, custom_field = nil)
    # A custom field's value as the field shows it (a list's label, a date in the user's format, Yes/No...)
    if custom_field
      return nil if value.blank?

      values = custom_field.multiple? ? value.split("\n") : [value]
      return safe_join(values.map { |v| custom_field.persisted? ? format_value(v, custom_field).to_s : v }, ', ')
    end
    # An appointment's type is blank, which still means something
    if key == 'event_type'
      return value == CustomerAppointment::CALL_OUT ? l(:label_call_out) : l(:label_appointment)
    end
    return nil if value.blank?

    case key
    when 'date'
      time = Time.zone.parse(value) rescue nil
      time ? format_time(time) : value
    when 'status'
      RedmineQboCalendar::AppointmentStatus.find(value)&.name || value
    when 'duration'
      "#{value} #{l(:label_days)}"
    when 'estimated_hours'
      "#{value} #{l(:label_hours)}"
    when 'partial_estimate'
      value == '1' ? l(:general_text_Yes) : l(:general_text_No)
    else
      appointment_journal_record(key, value) || value
    end
  end

  private

  # A record a *_id column names (customer, technician, estimate, or another plugin's, e.g. vehicle), through the
  # appointment's belongs_to; "#id" when it's been deleted
  def appointment_journal_record(key, value)
    reflection = CustomerAppointment.reflect_on_all_associations(:belongs_to).find { |r| r.foreign_key.to_s == key }
    return nil unless reflection && !reflection.polymorphic?

    record = reflection.klass.find_by(id: value)
    record ? record.to_s : "##{value}"
  rescue StandardError
    nil
  end
end
