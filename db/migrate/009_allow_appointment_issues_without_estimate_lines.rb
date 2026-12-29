# The MIT License (MIT)
#
# Copyright (c) 2026 rick barrette
#
# Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated documentation files (the "Software"), to deal in the Software without restriction, including without limitation the rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to permit persons to whom the Software is furnished to do so, subject to the following conditions:
#
# The above copyright notice and this permission notice shall be included in all copies or substantial portions of the Software.
#
# THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.
# Issues made with an appointment's New issue link are linked to it without an estimate line
class AllowAppointmentIssuesWithoutEstimateLines < ActiveRecord::Migration[7.0]
  def up
    change_column_null :appointment_estimate_issues, :estimate_id, true
    change_column_null :appointment_estimate_issues, :line_id, true
  end

  def down
    execute 'DELETE FROM appointment_estimate_issues WHERE estimate_id IS NULL OR line_id IS NULL'
    change_column_null :appointment_estimate_issues, :estimate_id, false
    change_column_null :appointment_estimate_issues, :line_id, false
  end
end
