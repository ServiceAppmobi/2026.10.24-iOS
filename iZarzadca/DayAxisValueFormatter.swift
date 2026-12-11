//
//  DayAxisValueFormatter.swift
//  iZarzadca
//
//  Created by Paweł Ryttel on 11.04.2017.
//  Copyright © 2017 iZarzadca. All rights reserved.
//

import Foundation
import DGCharts

class DayAxisValueFormatter : NSObject, AxisValueFormatter {
    var months = ["Jan", "Feb", "Mar", "Apr", "May", "Jun", "Jul", "Aug", "Sep", "Oct", "Nov", "Dec"]
    var chart: BarLineChartViewBase?
    
    
    init(for chart: BarLineChartViewBase) {
        super.init()
        
        self.chart = chart

    }
    
    func stringForValue(_ value: Double, axis: AxisBase?) -> String {
        let days = Int(value)
        let year: Int = determineYear(forDays: days)
        let month: Int = determineMonthForDay(ofYear: days)
        let monthName: String = months[month % months.count] 
        let yearName: String = "\(year)"
        if (chart?.visibleXRange)! > 30 * 6 {
            return "\(yearName) \(month % months.count)"
        }
        else {
            let dayOfMonth: Int = determineDayOfMonth(forDays: days, month: month + 12 * (year - 2016))
            var appendix: String = "th"
            switch dayOfMonth {
            case 1:
                appendix = "st"
            case 2:
                appendix = "nd"
            case 3:
                appendix = "rd"
            case 21:
                appendix = "st"
            case 22:
                appendix = "nd"
            case 23:
                appendix = "rd"
            case 31:
                appendix = "st"
            default:
                appendix = "th"
            }
            
            return dayOfMonth == 0 ? "" : "\(yearName)-\(monthName)-\(dayOfMonth)"
        }
    }
    
    func days(forMonth month: Int, year: Int) -> Int {
        // month is 0-based
        if month == 1 {
            var is29Feb: Bool = false
            if year < 1582 {
                is29Feb = (year < 1 ? year + 1 : year) % 4 == 0
            }
            else if year > 1582 {
                is29Feb = year % 4 == 0 && (year % 100 != 0 || year % 400 == 0)
            }
            
            return is29Feb ? 29 : 28
        }
        if month == 3 || month == 5 || month == 8 || month == 10 {
            return 30
        }
        return 31
    }
    
    func determineMonthForDay(ofYear dayOfYear: Int) -> Int {
        var month: Int = -1
        var days: Int = 0
        while days < dayOfYear {
            month = month + 1
            if month >= 12 {
                month = 0
            }
            let year: Int = determineYear(forDays: days)
            days += self.days(forMonth: month, year: year)
        }
        return max(month, 0)
    }
    
    func determineDayOfMonth(forDays days: Int, month: Int) -> Int {
        var count: Int = 0
        var daysForMonths: Int = 0
        while count < month {
            let year: Int = determineYear(forDays: days)
            daysForMonths += self.days(forMonth: count % 12, year: year)
            count += 1
        }
        return days - daysForMonths
    }
    
    func determineYear(forDays days: Int) -> Int {
        if days <= 366 {
            return 2016
        }
        else if days <= 730 {
            return 2017
        }
        else if days <= 1094 {
            return 2018
        }
        else if days <= 1458 {
            return 2019
        }
        
        return 2020
}
}
