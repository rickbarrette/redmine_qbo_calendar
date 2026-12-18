# The MIT License (MIT)
#
# Copyright (c) 2026 rick barrette
#
# Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated documentation files (the "Software"), to deal in the Software without restriction, including without limitation the rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to permit persons to whom the Software is furnished to do so, subject to the following conditions:
#
# The above copyright notice and this permission notice shall be included in all copies or substantial portions of the Software.
#
# THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.
# An appointment's history: who changed what, and when (like an issue's journals, in tables of its own, since
# Redmine's journals are made for issues: watchers, notification email)
class CreateAppointmentJournals < ActiveRecord::Migration[7.0]
  def change
    create_table :appointment_journals do |t|
      t.references :customer_appointment, null: false, index: true
      t.references :user, index: true
      t.datetime :created_on, null: false
    end

    create_table :appointment_journal_details do |t|
      t.references :appointment_journal, null: false, index: true
      t.string :prop_key, null: false
      t.text :old_value
      t.text :value
    end
  end
end
