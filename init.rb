#The MIT License (MIT)
#
#Copyright (c) 2026 rick barrette
#
#Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated documentation files (the "Software"), to deal in the Software without restriction, including without limitation the rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to permit persons to whom the Software is furnished to do so, subject to the following conditions:
#
#The above copyright notice and this permission notice shall be included in all copies or substantial portions of the Software.
#
#THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.

Redmine::Plugin.register :redmine_qbo_calendar do
  
  # About
  name 'Redmine QBO Calendar plugin'
  author 'Rick Barrette'
  description 'A plugin for Redmine to extend the capabilitys of the Redmine QuickBooks Online plugin to create customer appointments for the Redmine Calendar'
  version '2026.12.12'
  url 'https://github.com/rickbarrette/redmine_qbo_calendar'
  author_url 'https://barrettefabrication.com'
  requires_redmine version_or_higher: '7.0.0'

  # Appointment statuses. Labor products/services and the issues-from-estimates defaults are set in
  # redmine_qbo's plugin settings.
  # No saved statuses means the defaults (RedmineQboCalendar::AppointmentStatus::DEFAULTS)
  settings default: {}, partial: 'settings/qbo_calendar'

  # Add Holidays index to the Redmine Administration Menu
  menu :admin_menu, :holidays, { controller: 'holidays', action: 'index' }, caption: :label_holiday_plural,
       icon: 'qbo-calendar-event', plugin: :redmine_qbo_calendar, html: { class: 'icon' }

  # Ensure redmine_qbo is installed: creating issues from estimates and estimate labor hours live there
  # (from 2026.11.0; RedmineQboBilling.estimate_editor_link? from 2026.12.23)
  begin
    requires_redmine_plugin :redmine_qbo, version_or_higher: '2026.12.23'
  rescue Redmine::PluginNotFound
    raise 'Please install the redmine_qbo plugin (https://github.com/rickbarrette/redmine_qbo)'
  end

  # Global Permissions
  permission :view_customer_appointments, { customer_appointments: [:index, :show, :history, :week] }, global: true
  # customer_options feeds the estimate dropdown (and other plugins' lists) on the new and edit forms
  permission :add_customer_appointments, { customer_appointments: [:new, :create, :customer_options, :estimate_hours] }, global: true
  permission :edit_customer_appointments, { customer_appointments: [:edit, :update, :customer_options, :estimate_hours] }, global: true
  permission :delete_customer_appointments, { customer_appointments: [:destroy] }, global: true
  # Creating issues from an appointment's estimate is redmine_qbo's "Create issues from estimates"
  # Flag a calendar week "no new work": new appointments in it warn and need the override below
  permission :manage_no_work_weeks, { no_work_weeks: [:update] }, global: true
  # Save a new appointment in a no-new-work week anyway, after being warned
  permission :override_no_work_weeks, {}, global: true

  # Register top menu items
  menu :top_menu, :calendar, { controller: :calendars, action: :show }, caption: :label_calendar, if: Proc.new {User.current.logged?}
  
end

RedmineQboCalendar.setup