import UIKit
import DGCharts

final class VisitorsMarkerView: MarkerView {

    private lazy var visitorsLabel: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 16, weight: .semibold)
        label.textColor = .male
        return label
    }()

    private lazy var dateLabel: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 14, weight: .regular)
        label.textColor = .lightGray
        return label
    }()

    private let dates: [String]

    init(dates: [String]) {
        self.dates = dates
        let size = CGSize(width: 140, height: 56)
        super.init(frame: CGRect(origin: .zero, size: size))

        backgroundColor = .white
        layer.cornerRadius = 12
        layer.borderWidth = 1
        layer.borderColor = UIColor.lightGray.cgColor
        clipsToBounds = true

        addSubview(visitorsLabel)
        addSubview(dateLabel)
    }

    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func layoutSubviews() {
        super.layoutSubviews()
        let inset: CGFloat = 12
        visitorsLabel.frame = CGRect(
            x: inset,
            y: inset,
            width: bounds.width - inset * 2,
            height: 20
        )
        dateLabel.frame = CGRect(
            x: inset,
            y: visitorsLabel.frame.maxY + 4,
            width: bounds.width - inset * 2,
            height: 18
        )
    }

    override func refreshContent(entry: ChartDataEntry, highlight: Highlight) {
        let index = Int(entry.x.rounded())
        let dateText = (0..<dates.count).contains(index) ? dates[index] : ""

        visitorsLabel.text = String(format: "%.0f посетитель", entry.y)
        dateLabel.text = dateText

        layoutIfNeeded()
    }

    override func offsetForDrawing(atPoint point: CGPoint) -> CGPoint {
        let size = bounds.size
        return CGPoint(x: -size.width / 2, y: -size.height - 8)
    }
}
