# Appointments

An appointment books a customer's job on the calendar: the customer, estimate, technician, dates and hours. With vehicles installed, it has the vehicle too.

## Before booking

Book a job only once all its parts have arrived, except stocked maintenance items. Agree the technician and timing with the Foreman. What to gather and the steps are in [Scheduling](sop:Scheduling).

## Adding an appointment

* **From the calendar**: click the add button on a day.
* **From an estimate**: click **Add Appointment** on the estimate's page. The customer and estimate are filled in.
* **From the customer page**: tick an estimate (or a vehicle) first, then click **Add Appointment**.

Give it a short subject. Wait services, Fluid Film and Frame Evaluations use the subject formats in [Work Orders](sop:Work%20Orders#3.1%20Subject%20Naming), so they stand out on the calendar. Calendar subjects aren't seen by customers, so shorthand is fine.

Don't create work orders when booking: they're created when the vehicle is checked in.

## Hours, days and the estimate

Enter the **hours** (the billable labor hours) and how many **days** the vehicle will be in the shop. An appointment's hours can't be less than the labor hours on its estimate. Picking an estimate raises the hours to match.

To book only part of the job this time, tick **Partial estimate**. Then the hours can be lowered.

## Status

Each appointment has a status, such as scheduled or cancelled, shown by its color. An administrator sets up the list in the plugin's settings.

## The appointment page

The appointment page shows its details and the work orders already made from its estimate.

When the vehicle is checked in, **Create Issues from Estimate** opens the [Create issues](doc:qbo/issues-from-estimates) page. The new work orders get the appointment's dates, technician and vehicle.

**New issue** on the appointment page starts a single work order with the appointment's details.

## Past appointments

The customer page lists their upcoming appointments. **View all past appointments** opens their history.
