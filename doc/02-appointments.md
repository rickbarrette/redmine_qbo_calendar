# Appointments

An appointment books a customer's job on the calendar: the customer, estimate, technician, dates and hours.

## Adding an appointment

* **From the calendar**: click the add button on a day.
* **From an estimate**: click **Add Appointment** in the estimate page's **Actions** menu (the **⋯** under the title). The customer and estimate are filled in.
* **From the customer page**: tick an estimate first, then click **Add Appointment**.

To see what else is booked, click **Show calendar** next to the date. One week of appointments and call-outs opens under the date, with each day's booked hours.

* **Previous week** and **Next week** move through the calendar. **Today** goes back to this week.
* Click **Pick** on a day to use it. The time you entered stays the same.
* The days the appointment would take are outlined in blue, and follow the date and duration as you change them.
* Click an appointment for its details. Its links open in a new tab, so you don't lose what you've typed.
* Work orders aren't shown or counted here, only on the full calendar.

The calendar stays open the next time you add or edit an appointment on that computer, until you click **Hide calendar**.

Give it a short subject, so it's easy to spot on the calendar. Appointments can't be booked on holidays or non-working days. If a day becomes a holiday later, appointments already on it stay, and you can still edit or finish them.

## Hours, days and the estimate

Enter the **hours** of work and the **dates** the job takes. An appointment's hours can't be less than the labor hours on its estimate. Picking an estimate raises the hours to match.

To book only part of the job this time, tick **Partial estimate**. Then the hours can be lowered.

The estimate's page shows its appointment under the title: the date, time and status, with a link to the appointment. If it's booked more than once, every upcoming appointment is listed. Once they're all over, it shows the last one. Cancelled appointments don't show.

## Your own fields

An administrator can add fields to appointments under **Administration** › **Custom fields** › **New custom field** › **Appointments**, for example a bay number, a list of extras, or a *Keys dropped off* checkbox. They work like issue custom fields: any format Redmine offers (text, list, date, yes/no...), optionally required, with a default value.

The fields show on the appointment form and page, and changes to them show in its **History**. Call-outs don't have them. A required field is only checked when the appointment is added or its fields are edited, so the status buttons still work on appointments added before the field existed.

## Status

Each appointment has a status, such as scheduled or cancelled, shown by its color. An administrator sets up the list in the plugin's settings.

An administrator can also have a status set for you when the parts are in. When the last part on an estimate is marked **Received**, the estimate's upcoming appointments change to that status (for example, *Ready*), and a message on the estimate says so. Appointments that are already further along don't change. Unticking **Received** afterward doesn't change the appointment back.

The same can be set up for when the work is done. When an appointment's last open work order is closed (one on its estimate, or made with **New issue**), the appointment changes to the status your administrator picked (for example, *Completed*), and a message on the work order says so. Cancelled appointments don't change, and neither does a **Partial estimate** appointment that's still ahead. Reopening a work order doesn't change the appointment back.

## The appointment page

The appointment page shows its details and its work orders: the ones on its estimate, and the ones made with **New issue**.

Under the status buttons it says who added the appointment and when. Appointments added before December 2026 don't show this.

At the bottom, **History** lists every change: who made it, when, and what changed (for example, *Status changed from Scheduled to Ready*, or a new date or technician). It counts changes from the edit form, the status buttons and the calendar's right-click menu. A changed description shows as *Description updated*, without the old text.

* **Create Issues from Estimate** opens the [Create issues](doc:qbo/issues-from-estimates) page. The new work orders get the appointment's dates and technician.
* **New issue** starts a single work order with the appointment's details. The work order is linked to the appointment, even without an estimate: the appointment lists it, and the work order shows the appointment.

## Past appointments

The customer page lists their upcoming appointments. **View all past appointments** opens their history.
