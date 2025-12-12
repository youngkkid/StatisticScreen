import DGCharts

final class DateValueFormatter: AxisValueFormatter {
    private let dates: [String]

    init(dates: [String]) {
        self.dates = dates
    }

    func stringForValue(_ value: Double, axis: AxisBase?) -> String {
        let index = Int(value.rounded())
        guard index >= 0 && index < dates.count else { return "" }
        return dates[index]
    }
}
