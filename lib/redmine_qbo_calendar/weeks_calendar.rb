# The MIT License (MIT)
#
# Copyright (c) 2026 rick barrette
#
# Permission is hereby granted, free of charge, to any person obtaining a copy of this software and associated documentation files (the "Software"), to deal in the Software without restriction, including without limitation the rights to use, copy, modify, merge, publish, distribute, sublicense, and/or sell copies of the Software, and to permit persons to whom the Software is furnished to do so, subject to the following conditions:
#
# The above copyright notice and this permission notice shall be included in all copies or substantial portions of the Software.
#
# THE SOFTWARE IS PROVIDED "AS IS", WITHOUT WARRANTY OF ANY KIND, EXPRESS OR IMPLIED, INCLUDING BUT NOT LIMITED TO THE WARRANTIES OF MERCHANTABILITY, FITNESS FOR A PARTICULAR PURPOSE AND NONINFRINGEMENT. IN NO EVENT SHALL THE AUTHORS OR COPYRIGHT HOLDERS BE LIABLE FOR ANY CLAIM, DAMAGES OR OTHER LIABILITY, WHETHER IN AN ACTION OF CONTRACT, TORT OR OTHERWISE, ARISING FROM, OUT OF OR IN CONNECTION WITH THE SOFTWARE OR THE USE OR OTHER DEALINGS IN THE SOFTWARE.


module RedmineQboCalendar
  # Redmine's calendar over whole weeks, from the week a date is in: the Calendar page's Week and 4 weeks views
  # (Redmine's own has a month or one week). common/_calendar draws it like any other.
  class WeeksCalendar < Redmine::Helpers::Calendar
    attr_reader :weeks

    def initialize(date, lang, weeks)
      super(date, lang, :week)
      @weeks = weeks
      @enddt = @startdt + (weeks * 7) - 1
    end

    # No day is outside the period, so none is greyed as another month's
    def day_css_classes(day)
      super.sub('other-month', 'this-month')
    end
  end
end
