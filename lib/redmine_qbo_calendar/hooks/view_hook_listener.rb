#The MIT License (MIT)
#
#Copyright (c) 2026 rick barrette
#
#Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated documentation files (the "Software"), to deal in the Software without restriction, including without limitation the rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to permit persons to whom the Software is furnished to do so, subject to the following conditions:
#
#The above copyright notice and this permission notice shall be included in all copies or substantial portions of the Software.
#
#THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.

module RedmineQboCalendar
  module Hooks

    class ViewHookListener < Redmine::Hook::ViewListener

      # The stylesheet (the calendar, appointments and their blocks on other pages); the appointment form
      # loads its own script. Icons are Redmine's sprite plus our own in assets/images/icons.svg.
      def view_layouts_base_html_head(context = {})
        stylesheet_link_tag('customer_appointments', plugin: :redmine_qbo_calendar)
      end

      # redmine_qbo's estimate page: when the estimate is booked, under its title
      render_on :view_qbo_estimate_header, partial: 'customer_appointments/estimate_dates'
      
    end
  end
end