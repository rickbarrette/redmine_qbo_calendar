# Redmine QuickBooks Calendar

A plugin for Redmine that extends the functionality of the [Redmine QuickBooks Online](https://github.com/rickbarrette/redmine_qbo) plugin.

This plugin allows for adding customer appointment capability to the Redmine calendar.

---

## Staff guide

A how-to guide for shop staff is in [doc/](doc/). redmine_qbo's `{{qbo_doc_index}}` wiki macro lists its pages with redmine_qbo's own, and each opens in the project's wiki.

## Requirements

*   **Redmine:** 6.1+
    
*   **Parent Plugin:** [Redmine QuickBooks Online](https://github.com/rickbarrette/redmine_qbo) (must be installed and configured)

*   Version 2026.11.0 or newer of redmine_qbo: it creates issues from an appointment's estimate and works out the estimate's labor hours.

*   **Optional:** other plugins add their own appointment fields through the hooks below (e.g. [redmine_qbo_vehicles](https://github.com/rickbarrette/redmine_qbo_vehicles): the vehicle).

*   No outside icon fonts: icons are Redmine's own sprite plus the plugin's `assets/images/icons.svg` (Tabler outline icons, MIT), so nothing loads from a CDN.
    
---

## Compatibility

| Plugin Version | Redmine Version | Parent Plugin Version |
| --- | --- | --- |
| 2026.8.0+ | 7.0.x | 2026.8.0+ |
| 2026.10.0+ | 7.0.x | 2026.11.0+ |

---

## Features

Add appointments to the Redmine calendar with a QBO customer and estimate, plus whatever other plugins add (e.g. redmine_qbo_vehicles: the vehicle).

* An appointment's hours can't be less than its estimate's labor hours (the quantities of its lines with redmine_qbo's labor products/services). Picking an estimate raises the hours to match. Tick **Partial estimate** to schedule only part of it, and the hours can then be lowered (migration 006).
* The appointment page lists its issues: those linked to its estimate, and those made with its **New issue** link, which are linked to the appointment itself (with or without an estimate; migration 009). The new issue form says which appointment it's for, and the issue's page links back to it, for people who can view appointments.
* **Create Issues from Estimate** opens redmine_qbo's Create issues page with the appointment's dates and technician (and other plugins' fields, e.g. the vehicle).
* Estimate pages in redmine_qbo get an **Add appointment** link (in the page's "..." menu since redmine_qbo 2026.12.20). Other plugins can add to the new appointment through the `:qbo_calendar_appointment_params, { customer:, estimate_id:, custom_fields: }` hook (e.g. redmine_qbo_vehicles: the vehicle with the estimate's VIN).
* redmine_qbo's **Parts sheet** prints **SCHEDULED** and the date of the estimate's next appointment (one still on today counts; cancelled ones don't), for people who can view appointments.
* **Appointment statuses** are set up in the plugin's settings (Administration › Plugins › Configure): name, colour, whether the time counts toward the calendar's hours, and order (the first is the default). Renaming a status keeps its appointments; removing one in use asks which status to move them to. Statuses that don't count hours (e.g. Cancelled) stay on the calendar, crossed out.
* **When all parts are received** (plugin settings, off by default): marking the last part of an estimate Received (redmine_qbo's Ordered / Received boxes; labor and services aren't parts) sets the estimate's upcoming appointments to the status chosen there, e.g. Ready. Only appointments in the statuses ticked beside it (the first status by default) change, so one already in progress isn't set back. The change is in the appointment's history under whoever ticked the part, who doesn't need **Edit customer appointments**. It uses redmine_qbo's `:qbo_estimate_part_received` hook (redmine_qbo 2026.12.31 or later; with older versions nothing happens).
* **When all issues are completed** (plugin settings, off by default): closing an appointment's last open issue (the ones the appointment page lists) sets the appointment to the status chosen there, e.g. Completed, however the issue is closed. Any closed issue status counts. Only appointments in the statuses ticked beside it change (by default every status that counts hours, so never a cancelled one). Appointments that are already over change too; one marked **Partial estimate** that hasn't started yet doesn't, since its issues may not be made yet. The change is in the appointment's history under whoever closed the issue, who doesn't need **Edit customer appointments**. Reopening an issue doesn't change the appointment back.
* **Hours in a working day** (plugin setting, default 8): multi-day appointments count up to this many hours a day on the calendar, from their first day. Issues' estimated hours are spread over their working days from start to due date.
* **No-new-work weeks**: the checkbox under each week number on the calendar flags the week "no new work" and circles it in red. Opening a new appointment in a flagged week warns straight away, and saving one there (or moving or lengthening one into it) is stopped. Users with **Override no-new-work weeks** can tick "Schedule anyway" and save; flagging needs **Flag no-new-work weeks**. Call-outs aren't affected. Upgrading runs migration 005.
* **Filters**: the calendar's issue filters that mean something for appointments narrow them too: **Assignee** (the technician, or a call-out's employee; "me" is you, a group stands for its members), **Customer** (redmine_qbo's customer name filter) and **Project**. A note under the filters says which apply. The others (status, tracker, priority...) are about issues and leave appointments alone.
* **Who added it, and its history** (migrations 007 and 008): the appointment page says who added it and when, like an issue's "Added by", and lists every change below it in an issue-style **History** (who, when, each field from and to). Changes are kept by the model on every save, so the edit form, the status buttons and the calendar's status menu all count; other plugins' columns (e.g. the vehicle) are kept too and named through the appointment's `belongs_to`. The history has its own tables (`appointment_journals`, `appointment_journal_details`) rather than Redmine's journals, which are made for issues (watchers, notification email). Appointments added before this have no author. Deleting a user keeps their appointments and changes, by Anonymous.
* **Week, 4 weeks and month views**: buttons above the calendar (`calendar_view=week|4weeks|month`, with `start=YYYY-MM-DD` for the first two). 4 weeks starts with the current week. The view is kept in each user's preferences; links with just a year and month still open the month.
* **Calendar on the appointment form**: **Show calendar** beside the date opens one week of appointments and call-outs (`customer_appointments/week`, for users who can view appointments), with each day's hours, holidays and no-new-work weeks. Previous/next week, and **Pick** sets the date, keeping the time. The days the appointment would take are outlined. Whether it's open is remembered in the browser.
* **On the estimate page**: an estimate's upcoming appointments (or its last one) show under its title, with date, time and status, through redmine_qbo's `:view_qbo_estimate_header` hook (redmine_qbo 2026.12.29 or later; older versions just don't show it).
* **Custom fields** (Administration › Custom fields › Appointments): Redmine's own custom fields, of any format Redmine offers for them, on the appointment form and page (in two columns under the details), and kept in the history (as `cf_<id>`). Call-outs have none, so a required field never stops one; a required field is checked when the appointment is added or its fields are edited (Redmine's rule), so status changes on older appointments still save. They're visible to everyone who can view appointments (appointments are global, so there are no roles or projects to narrow them). `CustomerAppointment` includes `Redmine::Acts::Customizable` itself, since Redmine adds it to `ApplicationRecord` only.
* **Call-outs**: an employee off work, added with the button next to each day's add button. They show at the top of the day in red stripes, have no customer or status, and never count toward hours. Upgrading (migration 004) turns appointments with the old Call_Out status into call-outs.

---

### Hooks for other plugins

Other plugins add their own appointment fields (redmine_qbo_vehicles adds the vehicle) without code in this plugin. Data hooks are called with `Redmine::Hook.call_hook`; view hooks return HTML.

Type|Hook|Use
---|---|---
Hook|:qbo_calendar_appointment_attributes | Return attribute names the appointment form may save (e.g. `[:vehicle_id]`). Your plugin adds the column and association
Hook|:qbo_calendar_appointment_preloads | Return associations to read with lists of appointments (e.g. `[:vehicle]`)
Hook|:qbo_calendar_new_appointment, { appointment:, params: } | Fill in your fields on a new appointment from the link's params
Hook|:qbo_calendar_customer_options, { customer: } | Return `{ select_id => [{ id:, name: }] }`: the options of your form selects that depend on the customer, reloaded when it changes. Give those selects `data-customer-option`
Hook|:qbo_calendar_new_issue_params, { appointment: } | Return params added to the appointment page's New issue link
Hook|:qbo_calendar_appointment_params, { customer:, estimate_id:, custom_fields: } | Return params added to an estimate page's Add appointment link
View|:view_customer_appointments_form_details, { form:, appointment: } | Fields on the appointment form (customer appointments, not call-outs)
View|:view_customer_appointments_show_details, { appointment: } | Attributes on the appointment page (`<div class="attribute">`)
View|:view_customer_appointments_show_contextual, { appointment: } | Links in the appointment page's top-right actions (e.g. redmine_qbo_tickets' Print key ticket)
View|:view_customer_appointments_list_header, { list: } / :view_customer_appointments_list_row, { list:, appointment: } | A column (`<th>` / `<td>`) in the appointment lists; `list` is `:index`, `:history` or `:my_page`
View|:view_customer_appointments_tooltip, { appointment: } | Rows (`<tr>`) in the calendar's appointment tooltip
View|:view_customer_appointments_tooltip_actions, { appointment: } | Links beside Open Appointment at the bottom of the calendar's appointment tooltip (e.g. redmine_qbo_tickets' Print key ticket)
View|:view_customer_appointments_calendar_event, { appointment: } | Details under the customer on the calendar (start each with `<br/>`)
View|:show_customer_appointment, { appointment: } | Anything at the bottom of the appointment page

## Screenshots

All names and figures are made up.

<table>
<tr><td width="50%"><img src="Screenshots/calendar.png" alt="The calendar: appointments by status, call-outs, a holiday, hours per day and a no-new-work week"><br><sub>The calendar: appointments by status, call-outs, a holiday, hours per day and a no-new-work week</sub></td><td width="50%"><img src="Screenshots/appointment.png" alt="An appointment with its customer, vehicle, estimate and the estimate's issues"><br><sub>An appointment with its customer, vehicle, estimate and the estimate's issues</sub></td></tr>
<tr><td width="50%"><img src="Screenshots/new_appointment.png" alt="A new appointment from an estimate, in a no-new-work week"><br><sub>A new appointment from an estimate, in a no-new-work week</sub></td><td width="50%"><img src="Screenshots/history.png" alt="Appointment history"><br><sub>Appointment history</sub></td></tr>
<tr><td width="50%"><img src="Screenshots/my_page.png" alt="Upcoming appointments on My page"><br><sub>Upcoming appointments on My page</sub></td><td width="50%"><img src="Screenshots/estimate.png" alt="Add Appointment on an estimate"><br><sub>Add Appointment on an estimate</sub></td></tr>
<tr><td width="50%"><img src="Screenshots/settings.png" alt="Appointment statuses and hours in a working day"><br><sub>Appointment statuses and hours in a working day</sub></td><td width="50%"><img src="Screenshots/holidays.png" alt="Holidays"><br><sub>Holidays</sub></td></tr>
</table>

## Installation

1.  **Clone the plugin**
    

Navigate to your Redmine plugins directory:

```bash
cd /path/to/redmine/plugins  
git clone https://github.com/rickbarrette/redmine_qbo_calendar.git  
cd redmine_qbo_calendar  
  
# Optional: checkout a specific version  
git checkout <tag>
```


2.  **Install dependencies**
    
```bash
bundle install
```

3.  **Migrate your database**
    
```bash
bundle exec rake redmine:plugins:migrate RAILS_ENV=production
```

4.  **Restart Redmine**
    

Restart your application server (Puma, Passenger, etc.) to initialize the plugin hooks.

---

## Usage

1. Managing Customer Appointments
    * Viewing the Calendar: Navigate to the Customer Calendar tab within a project or via the top menu to view scheduled customer appointments.
    * Adding Appointments: Click on available days on the calendar grid to schedule a new appointment (restricted by user permissions, working days, and configured holidays).
    * Editing & Deleting: Existing appointments can be modified or removed directly from the calendar interface depending on user privileges.
    * My Page Integration: Users can add the My Upcoming Appointments block to their personal My Page dashboard to see their next appointments as the technician, one row per working day.

2. Holidays and Non-Working Days
Administrators can manage the holiday calendar to prevent appointments from being scheduled on non-working days.
    * Go to Administration -> Holidays (or the corresponding holidays menu item).
    * Fixed Holidays: Set specific dates (e.g., December 25th) that recur annually or apply to a single year.
    * Dynamic Holidays: Configure rules for floating holidays (e.g., the 1st Monday of September).
    * Validation: The system automatically blocks appointment creation on standard weekends, non-working days, and defined holidays. An appointment already on a day that becomes a holiday can still be edited; the day is only checked when the appointment is moved.

3. Permissions & Global Access
Appointment permissions are configured globally to apply system-wide:
    1. Navigate to Administration -> Roles and permissions.
    2.  Scroll to the global permissions section.
    3.  Assign the following permissions as needed based on user roles (such as Non-member or custom staff roles):
        * View customer appointments
        * Add customer appointments
        * Edit customer appointments
        * Delete customer appointments

---

## License

> The MIT License (MIT)
> 
> Copyright (c) 2026 Rick Barrette
> 
> Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated documentation files (the "Software"), to deal in the Software without restriction, including without limitation the rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to permit persons to whom the Software is furnished to do so, subject to the following conditions:
> 
> The above copyright notice and this permission notice shall be included in all copies or substantial portions of the Software.
> 
> THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.
