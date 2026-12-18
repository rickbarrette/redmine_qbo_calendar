# Appointments

An appointment books a customer's job on the calendar: the customer, estimate, technician, dates and hours.

## Adding an appointment

* **From the calendar**: click the add button on a day.
* **From an estimate**: click **Add Appointment** in the estimate page's **Actions** menu (the **⋯** under the title). The customer and estimate are filled in.
* **From the customer page**: tick an estimate first, then click **Add Appointment**.

Give it a short subject, so it's easy to spot on the calendar. Appointments can't be booked on holidays or non-working days.

## Hours, days and the estimate

Enter the **hours** of work and the **dates** the job takes. An appointment's hours can't be less than the labor hours on its estimate. Picking an estimate raises the hours to match.

To book only part of the job this time, tick **Partial estimate**. Then the hours can be lowered.

## Your own fields

An administrator can add fields to appointments under **Administration** › **Custom fields** › **New custom field** › **Appointments**, for example a bay number, a list of extras, or a *Keys dropped off* checkbox. They work like issue custom fields: any format Redmine offers (text, list, date, yes/no...), optionally required, with a default value.

The fields show on the appointment form and page, and changes to them show in its **History**. Call-outs don't have them. A required field is only checked when the appointment is added or its fields are edited, so the status buttons still work on appointments added before the field existed.

## Status

Each appointment has a status, such as scheduled or cancelled, shown by its color. An administrator sets up the list in the plugin's settings.

## The appointment page

The appointment page shows its details and the work orders already made from its estimate.

Under the status buttons it says who added the appointment and when. Appointments added before December 2026 don't show this.

At the bottom, **History** lists every change: who made it, when, and what changed (for example, *Status changed from Scheduled to Ready*, or a new date or technician). It counts changes from the edit form, the status buttons and the calendar's right-click menu. A changed description shows as *Description updated*, without the old text.

* **Create Issues from Estimate** opens the [Create issues](doc:qbo/issues-from-estimates) page. The new work orders get the appointment's dates and technician.
* **New issue** starts a single work order with the appointment's details.

## Past appointments

The customer page lists their upcoming appointments. **View all past appointments** opens their history.
