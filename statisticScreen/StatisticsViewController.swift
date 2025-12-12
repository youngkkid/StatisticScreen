import UIKit
import RxSwift
import RxCocoa
import StatisticsCore
import PinLayout
import DGCharts

final class StatisticsViewController: UIViewController {
    
     enum Period: CaseIterable {
        case day, week, month
    }
    
     enum AgePeriod: CaseIterable {
        case today, week, month, allTime
    }
    
//    MARK: - Properties
    
    private let repository: StatisticsRepository
    private let disposeBag = DisposeBag()
    
    private var currentPeriod: StatsPeriod = .day
    private var selectedPeriod: Period = .day
    private var selectedAgePeriod: AgePeriod = .today
    
    private var periodButtons: [Period: UIButton] = [:]
    private var agePeriodButtons: [AgePeriod: UIButton] = [:]
    private var frequentVisitorRows: [UIView] = []
    
    private lazy var visitorsShortDates: [String] = makeVisitorsDates(pattern: "dd.MM")
    private lazy var visitorsFullDates: [String] = makeVisitorsDates(pattern: "d MMMM")
    
    private let avatarCache = NSCache<NSURL, UIImage>()
    
    private let scrollView = UIScrollView()
    private let contentView = UIView()
    private let refreshControl = UIRefreshControl()
    
    private lazy var visitorsSummaryCardView: UIView = {
        let view = UIView()
        view.backgroundColor = .cardBackground
        view.layer.cornerRadius = 16
        view.layer.masksToBounds = true
        return view
    }()
    
    private lazy var visitorsSummaryChartCardView: UIView = {
        let view = UIView()
        view.backgroundColor = .cardBackground
        view.layer.cornerRadius = 16
        view.layer.masksToBounds = true
        return view
    }()
    
    private let visitorsSummaryChartView = LineChartView()
    
    private lazy var titleLabel: UILabel = {
        let label = UILabel()
        label.text = "Статистика"
        label.font = .systemFont(ofSize: 32, weight: .bold)
        label.textColor = .black
        return label
    }()
    
    private lazy var visitorsTitleLabel: UILabel = {
        let label = UILabel()
        label.text = "Посетители"
        label.font = .systemFont(ofSize: 20, weight: .bold)
        label.textColor = .black
        return label
    }()
    
    private lazy var visitorsCountLabel: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 20, weight: .bold)
        label.textColor = .black
        return label
    }()
    
    private lazy var visitorsTrendLabel: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 14, weight: .regular)
        label.textColor = .darkGray
        label.numberOfLines = 0
        return label
    }()
    
    private lazy var visitorsPreviewImageView: UIImageView = {
        let imageView = UIImageView(image: UIImage(resource: .visitorsLineGreen))
        imageView.contentMode = .scaleAspectFit
        return imageView
    }()
    
    private lazy var visitorsTrendArrowImageView: UIImageView = {
        let imageView = UIImageView(image: UIImage(resource: .arrowUp))
        return imageView
    }()
    
    private lazy var periodButtonStackView: UIStackView = {
        let stack = UIStackView()
        stack.axis = .horizontal
        stack.spacing = 8
        stack.distribution = .fillProportionally
        return stack
    }()
    
    private lazy var frequentVisitorsTitleLabel: UILabel = {
        let label = UILabel()
        label.text = "Чаще всех посещают Ваш профиль"
        label.font = .systemFont(ofSize: 20, weight: .bold)
        return label
    }()
    
    private lazy var frequentVisitorsCardView: UIView = {
        let view = UIView()
        view.backgroundColor = .cardBackground
        view.layer.cornerRadius = 16
        view.layer.masksToBounds = true
        return view
    }()
    
    private lazy var genderAndAgeTitleLabel: UILabel = {
        let label = UILabel()
        label.text = "Пол и возраст"
        label.font = .systemFont(ofSize: 20, weight: .bold)
        return label
    }()
    
    private lazy var genderAndAgeCardView: UIView = {
        let view = UIView()
        view.backgroundColor = .cardBackground
        view.layer.cornerRadius = 16
        view.layer.masksToBounds = true
        return view
    }()
    
    private let genderPieChartView = PieChartView()
    
    private lazy var legendStackView: UIStackView = {
        let stack = UIStackView()
        stack.axis = .horizontal
        stack.spacing = 24
        stack.alignment = .center
        return stack
    }()
    
    private lazy var genderSeparatorView: UIView = {
        let view = UIView()
        view.backgroundColor = .sep
        return view
    }()
    
    private lazy var ageGroupsStackView: UIStackView = {
        let stack = UIStackView()
        stack.axis = .vertical
        stack.spacing = 12
        stack.alignment = .fill
        return stack
    }()
    
    private lazy var agePeriodScrollView: UIScrollView = {
        let scrollView = UIScrollView()
        scrollView.showsHorizontalScrollIndicator = false
        scrollView.showsVerticalScrollIndicator = false
        scrollView.bounces = true
        return scrollView
    }()
    
    private lazy var agePeriodButtonStackView: UIStackView = {
        let stack = UIStackView()
        stack.axis = .horizontal
        stack.spacing = 12
        stack.distribution = .fillProportionally
        return stack
    }()
    
    private lazy var followersTitleLabel: UILabel = {
        let label = UILabel()
        label.text = "Наблюдатели"
        label.font = .systemFont(ofSize: 20, weight: .bold)
        label.textColor = .black
        return label
    }()
    
    private lazy var followersCardView: UIView = {
        let view = UIView()
        view.backgroundColor = .cardBackground
        view.layer.cornerRadius = 16
        view.layer.masksToBounds = true
        return view
    }()
    
    private lazy var followersGainedChartImageView: UIImageView = {
        let imageView = UIImageView(image: UIImage(resource: .visitorsLineGreen))
        imageView.contentMode = .scaleAspectFit
        return imageView
    }()
    
    private lazy var followersLostChartImageView: UIImageView = {
        let imageView = UIImageView(image: UIImage(resource: .visitorsLineRed))
        imageView.contentMode = .scaleAspectFit
        return imageView
    }()
    
    private lazy var followersGainedCountLabel: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 20, weight: .bold)
        label.textColor = .black
        return label
    }()
    
    private lazy var followersGainedArrowImageView: UIImageView = {
        let imageView = UIImageView(image: UIImage(resource: .arrowUp))
        return imageView
    }()
    
    private lazy var followersGainedDescriptionLabel: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 15, weight: .medium)
        label.textColor = .lightGray
        label.numberOfLines = 0
        label.text = "Новые наблюдатели в\nэтом месяце"
        return label
    }()
    
    private lazy var followersLostCountLabel: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 20, weight: .bold)
        label.textColor = .black
        return label
    }()
    
    private lazy var followersLostArrowImageView: UIImageView = {
        let imageView = UIImageView(image: UIImage(resource: .arrowDown))
        return imageView
    }()
    
    private lazy var followersLostDescriptionLabel: UILabel = {
        let label = UILabel()
        label.font = .systemFont(ofSize: 15, weight: .medium)
        label.textColor = .lightGray
        label.numberOfLines = 0
        label.text = "Пользователи перестали\nза Вами наблюдать"
        return label
    }()
    
    private lazy var followersSeparatorView: UIView = {
        let view = UIView()
        view.backgroundColor = .background
        return view
    }()
    
    // MARK: - Initializers
    
    init(repository: StatisticsRepository) {
        self.repository = repository
        super.init(nibName: nil, bundle: nil)
    }
    
    required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }
    
    // MARK: - Lifecycle
    
    override func viewDidLoad() {
        super.viewDidLoad()
        
        view.backgroundColor = .background
        setupViews()
        scrollView.refreshControl = refreshControl
        setupPeriodButtons()
        setupAgePeriodButtons()
        setupRefreshControlBinding()
        bindStatistics()
    }
    
    override func viewDidLayoutSubviews() {
        super.viewDidLayoutSubviews()
        
        layoutRoot()
        layoutVisitorsSection()
        layoutFrequentVisitorsSection()
        layoutGenderAndAgeSection()
        layoutFollowersSection()
        layoutScrollContent()
    }
    
    // MARK: - Layout
    
    private func layoutRoot() {
        let safeTop = view.pin.safeArea.top
        
        scrollView.pin
            .top(safeTop)
            .left()
            .right()
            .bottom()
        
        contentView.pin
            .top(48)
            .horizontally()
            .width(of: scrollView)
    }
    
    private func layoutVisitorsSection() {
        titleLabel.pin
            .top(16)
            .horizontally(16)
            .sizeToFit(.width)
        
        visitorsTitleLabel.pin
            .below(of: titleLabel)
            .marginTop(32)
            .horizontally(16)
            .sizeToFit(.width)
        
        visitorsSummaryCardView.pin
            .below(of: visitorsTitleLabel)
            .marginTop(12)
            .horizontally(16)
            .height(96)
        
        visitorsPreviewImageView.pin
            .top(24)
            .left(16)
            .width(90)
            .height(48)
        
        visitorsCountLabel.pin
            .top(24)
            .after(of: visitorsPreviewImageView).marginLeft(24)
            .sizeToFit()
        
        visitorsTrendArrowImageView.pin
            .vCenter(to: visitorsCountLabel.edge.vCenter)
            .after(of: visitorsCountLabel).marginLeft(4)
            .width(16)
            .height(16)
        
        visitorsTrendLabel.pin
            .below(of: visitorsCountLabel)
            .marginTop(7)
            .after(of: visitorsPreviewImageView).marginLeft(24)
            .right(16)
            .sizeToFit()
        
        periodButtonStackView.pin
            .below(of: visitorsSummaryCardView)
            .marginTop(16)
            .left(16)
            .right(25)
            .height(32)
        
        visitorsSummaryChartCardView.pin
            .below(of: periodButtonStackView)
            .marginTop(16)
            .horizontally(16)
            .height(208)
        
        visitorsSummaryChartView.pin
            .top(10)
            .left(15)
            .right(32)
            .bottom(10)
    }
    
    private func layoutFrequentVisitorsSection() {
        frequentVisitorsTitleLabel.pin
            .below(of: visitorsSummaryChartCardView)
            .marginTop(24)
            .horizontally(16)
            .sizeToFit(.width)
        
        frequentVisitorsCardView.pin
            .below(of: frequentVisitorsTitleLabel)
            .marginTop(12)
            .horizontally(16)
        
        var currentY: CGFloat = 12
        
        for (index, row) in frequentVisitorRows.enumerated() {
            row.pin
                .top(currentY)
                .horizontally(0)
                .height(56)
            
            guard
                let avatarView = row.viewWithTag(1),
                let initialsLabel = row.viewWithTag(2),
                let nameLabel = row.viewWithTag(3),
                let arrowImageView = row.viewWithTag(4)
            else {
                currentY = row.frame.maxY + 12
                continue
            }
            
            avatarView.pin
                .top(12)
                .left(16)
                .bottom(12)
                .width(38)
                .height(38)
            
            initialsLabel.pin.all()
            
            if let onlineDotView = row.viewWithTag(5) {
                onlineDotView.pin
                    .left(45)
                    .top(41)
                    .bottom(13)
                    .width(8)
                    .height(8)
            }
            
            if let separatorView = row.viewWithTag(6) {
                separatorView.isHidden = (index == frequentVisitorRows.count - 1)
                
                if !separatorView.isHidden {
                    separatorView.pin
                        .left(66)
                        .right()
                        .bottom()
                        .height(0.5)
                }
            }
            
            nameLabel.pin
                .top(20)
                .after(of: avatarView).marginLeft(12)
                .right(40)
                .sizeToFit(.width)
            
            arrowImageView.pin
                .vCenter()
                .right(16)
                .sizeToFit()
            
            currentY = row.frame.maxY + 6
        }
        
        frequentVisitorsCardView.pin.height(currentY)
    }
    
    private func layoutGenderAndAgeSection() {
        genderAndAgeTitleLabel.pin
            .below(of: frequentVisitorsCardView)
            .marginTop(24)
            .horizontally(16)
            .sizeToFit(.width)
        
        agePeriodScrollView.pin
            .below(of: genderAndAgeTitleLabel)
            .marginTop(12)
            .left()
            .right()
            .height(32)
        
        agePeriodButtonStackView.pin
            .top()
            .left(16)
            .height(32)
            .width(381)
        
        agePeriodScrollView.contentSize = CGSize(
            width: agePeriodButtonStackView.frame.maxX + 16,
            height: 32
        )
        
        genderAndAgeCardView.pin
            .below(of: agePeriodScrollView)
            .marginTop(12)
            .left(16)
            .right(16)
            .height(529)
        
        genderPieChartView.pin
            .top(1)
            .hCenter()
            .width(152)
            .height(180)
        
        legendStackView.pin
            .below(of: genderPieChartView)
            .marginTop(6)
            .left(40)
            .right(22)
            .height(20)
        
        genderSeparatorView.pin
            .below(of: legendStackView)
            .marginTop(20)
            .left()
            .right()
            .height(0.5)
        
        ageGroupsStackView.pin
            .below(of: genderSeparatorView)
            .marginTop(20)
            .left(24)
            .right(16)
            .height(261)
    }
    
    private func layoutFollowersSection() {
        followersTitleLabel.pin
            .below(of: genderAndAgeCardView)
            .marginTop(28)
            .left(16)
            .sizeToFit()
        
        followersCardView.pin
            .below(of: followersTitleLabel)
            .marginTop(12)
            .left(16)
            .right(16)
            .height(200)
        
        let rowHeight: CGFloat = 100
        
        followersGainedChartImageView.pin
            .top(16)
            .left(16)
            .width(90)
            .height(48)
        
        followersGainedCountLabel.pin
            .top(22)
            .after(of: followersGainedChartImageView).marginLeft(16)
            .sizeToFit()
        
        followersGainedArrowImageView.pin
            .vCenter(to: followersGainedCountLabel.edge.vCenter)
            .after(of: followersGainedCountLabel).marginLeft(4)
            .width(16)
            .height(16)
        
        followersGainedDescriptionLabel.pin
            .below(of: followersGainedCountLabel)
            .marginTop(4)
            .after(of: followersGainedChartImageView).marginLeft(16)
            .right(16)
            .sizeToFit(.width)
        
        followersSeparatorView.pin
            .horizontally()
            .top(rowHeight)
            .height(0.5)
        
        followersLostChartImageView.pin
            .below(of: followersSeparatorView)
            .marginTop(16)
            .left(16)
            .width(90)
            .height(48)
        
        followersLostCountLabel.pin
            .top(rowHeight + 18)
            .after(of: followersLostChartImageView).marginLeft(16)
            .sizeToFit()
        
        followersLostArrowImageView.pin
            .vCenter(to: followersLostCountLabel.edge.vCenter)
            .after(of: followersLostCountLabel).marginLeft(4)
            .width(16)
            .height(16)
        
        followersLostDescriptionLabel.pin
            .below(of: followersLostCountLabel)
            .marginTop(4)
            .after(of: followersLostChartImageView).marginLeft(16)
            .right(16)
            .sizeToFit(.width)
    }
    
    private func layoutScrollContent() {
        contentView.pin.wrapContent(.vertically)
        scrollView.contentSize = contentView.frame.size
        
        let bottomInset = view.pin.safeArea.bottom + 24

        scrollView.contentInset = UIEdgeInsets(
            top: 0,
            left: 0,
            bottom: bottomInset,
            right: 0
        )
        scrollView.verticalScrollIndicatorInsets.bottom = bottomInset
    }
    
    // MARK: - Bind
    
    private func bindStatistics() {
        repository
            .observeStatistics(for: currentPeriod)
            .observe(on: MainScheduler.instance)
            .subscribe(onNext: { [weak self] snapshot in
                self?.render(snapshot)
            })
            .disposed(by: disposeBag)
    }
    
    private func render(_ snapshot: StatisticsSnapshot) {
        visitorsCountLabel.text = "\(snapshot.visitorsSummary.total)"
        visitorsTrendLabel.text = snapshot.visitorsSummary.trendText
        configureVisitorsChart()
        
        renderFrequentVisitors(snapshot)
        renderGenderLegendAndChart(snapshot)
        renderAgeGroups(snapshot)
        renderFollowers(snapshot)
        
        view.setNeedsLayout()
        view.layoutIfNeeded()
    }
    
    private func renderFrequentVisitors(_ snapshot: StatisticsSnapshot) {
        frequentVisitorRows.forEach { $0.removeFromSuperview() }
        frequentVisitorRows.removeAll()
        
        snapshot.frequentVisitors.forEach { visitor in
            let row = makeFrequentVisitorRow(visitor: visitor)
            frequentVisitorsCardView.addSubview(row)
            frequentVisitorRows.append(row)
        }
    }
    
    private func loadAvatar(for visitor: ProfileVisitor, into imageView: UIImageView, placeholderLabel: UILabel) {
        guard let url = visitor.avatarUrl else {
            return
        }
        
        let nsUrl = url as NSURL
        
        if let cached = avatarCache.object(forKey: nsUrl) {
            imageView.image = cached
            placeholderLabel.isHidden = true
            return
        }

        URLSession.shared.dataTask(with: url) { [weak self] data, _, _ in
            guard
                let self,
                let data,
                let image = UIImage(data: data)
            else { return }

            self.avatarCache.setObject(image, forKey: nsUrl)

            DispatchQueue.main.async {
                imageView.image = image
                placeholderLabel.isHidden = true
            }
        }.resume()

    }
    
    private func renderGenderLegendAndChart(_ snapshot: StatisticsSnapshot) {
        legendStackView.arrangedSubviews.forEach { $0.removeFromSuperview() }
        
        let distribution = snapshot.genderDistribution
        let legendItems: [(String, Int, UIColor)] = [
            ("Мужчины", distribution.malePercent, .male),
            ("Женщины", distribution.femalePercent, .female)
        ]
        
        legendItems.forEach { title, percent, color in
            let rowView = makeLegendRow(title: title, percent: percent, color: color)
            legendStackView.addArrangedSubview(rowView)
        }
        
        configureGenderChart(distribution)
    }
    
    private func renderAgeGroups(_ snapshot: StatisticsSnapshot) {
        ageGroupsStackView.arrangedSubviews.forEach { $0.removeFromSuperview() }
        
        let maleGroups = snapshot.genderAge.ageGroups
        let femaleGroups = snapshot.ageGroups
        let count = min(maleGroups.count, femaleGroups.count)
        
        for index in 0..<count {
            let range = index < maleGroups.count ? maleGroups[index].range :
                        index < femaleGroups.count ? femaleGroups[index].range : ""
            let malePercent = index < maleGroups.count ? maleGroups[index].percent : 0
            let femalePercent = index < femaleGroups.count ? femaleGroups[index].percent : 0
            
            let rowView = makeAgeGroupRow(range: range,
                                          malePercent: malePercent,
                                          femalePercent: femalePercent)
            ageGroupsStackView.addArrangedSubview(rowView)
        }
    }
    
    private func renderFollowers(_ snapshot: StatisticsSnapshot) {
        let followersSummary = snapshot.followersSummary
        followersGainedCountLabel.text = "\(followersSummary.newFollowers)"
        followersLostCountLabel.text = "\(followersSummary.unfollowed)"
    }
    
    // MARK: - Charts
    
    private func configureVisitorsChart() {
        let entries = (0..<7).map { index in
            ChartDataEntry(x: Double(index), y: Double.random(in: 20...40))
        }
        
        let dataSet = LineChartDataSet(entries: entries, label: "")
        dataSet.lineWidth = 3
        dataSet.colors = [.male]
        dataSet.mode = .linear
        dataSet.drawCirclesEnabled = true
        dataSet.circleRadius = 5
        dataSet.circleColors = [.male]
        dataSet.drawCircleHoleEnabled = true
        dataSet.circleHoleRadius = 2.5
        dataSet.circleHoleColor = .white
        dataSet.drawValuesEnabled = false
        dataSet.highlightEnabled = true
        dataSet.highlightColor = .male
        dataSet.highlightLineDashLengths = [4, 4]
        dataSet.highlightLineWidth = 1.2
        dataSet.drawVerticalHighlightIndicatorEnabled = true
        dataSet.drawHorizontalHighlightIndicatorEnabled = false
        
        visitorsSummaryChartView.legend.enabled = false
        visitorsSummaryChartView.rightAxis.enabled = false
        
        let leftAxis = visitorsSummaryChartView.leftAxis
        leftAxis.enabled = true
        leftAxis.drawAxisLineEnabled = false
        leftAxis.drawLabelsEnabled = false
        leftAxis.drawGridLinesEnabled = true
        leftAxis.gridColor = UIColor.lightGray.withAlphaComponent(0.4)
        leftAxis.gridLineDashLengths = [4, 4]
        
        let yValues = entries.map { $0.y }
        if let minY = yValues.min(), let maxY = yValues.max() {
            let range = maxY - minY
            leftAxis.axisMinimum = minY - range * 0.1
            leftAxis.axisMaximum = maxY + range * 0.3
        }
        leftAxis.setLabelCount(3, force: true)
        
        let xAxis = visitorsSummaryChartView.xAxis
        xAxis.enabled = true
        xAxis.drawAxisLineEnabled = false
        xAxis.drawGridLinesEnabled = false
        xAxis.labelPosition = .bottom
        xAxis.labelFont = .systemFont(ofSize: 10)
        xAxis.labelTextColor = .lightGray
        xAxis.valueFormatter = DateValueFormatter(dates: visitorsShortDates)
        xAxis.granularity = 1
        xAxis.axisMinimum = -0.3
        xAxis.axisMaximum = Double(visitorsShortDates.count - 1) + 0.3
        
        visitorsSummaryChartView.setExtraOffsets(left: 8, top: 8, right: 8, bottom: 16)
        visitorsSummaryChartView.scaleXEnabled = false
        visitorsSummaryChartView.scaleYEnabled = false
        visitorsSummaryChartView.pinchZoomEnabled = false
        visitorsSummaryChartView.doubleTapToZoomEnabled = false
        visitorsSummaryChartView.dragEnabled = false
        visitorsSummaryChartView.highlightPerTapEnabled = true
        visitorsSummaryChartView.isUserInteractionEnabled = true
        
        let data = LineChartData(dataSet: dataSet)
        data.setDrawValues(false)
        visitorsSummaryChartView.data = data
        
        let marker = VisitorsMarkerView(dates: visitorsFullDates)
        marker.chartView = visitorsSummaryChartView
        visitorsSummaryChartView.marker = marker
    }
    
    private func configureGenderChart(_ distribution: GenderDistribution) {
        let entries = [
            PieChartDataEntry(value: Double(distribution.malePercent), label: nil),
            PieChartDataEntry(value: Double(distribution.femalePercent), label: nil)
        ]
        
        let dataSet = PieChartDataSet(entries: entries, label: "")
        dataSet.colors = [.male, .female]
        dataSet.drawValuesEnabled = false
        dataSet.sliceSpace = 6
        dataSet.selectionShift = 0
        
        let data = PieChartData(dataSet: dataSet)
        genderPieChartView.data = data
        
        genderPieChartView.drawEntryLabelsEnabled = false
        genderPieChartView.legend.enabled = false
        genderPieChartView.highlightPerTapEnabled = false
        genderPieChartView.chartDescription.enabled = false
        genderPieChartView.usePercentValuesEnabled = false
        
        genderPieChartView.holeRadiusPercent = 0.90
        genderPieChartView.transparentCircleRadiusPercent = 0.90
        genderPieChartView.holeColor = .white
        
        genderPieChartView.rotationAngle = 125
        genderPieChartView.noDataText = ""
        genderPieChartView.isUserInteractionEnabled = false
    }
    
    private func makeVisitorsDates(pattern: String) -> [String] {
        let formatter = DateFormatter()
        formatter.dateFormat = pattern
        formatter.locale = Locale(identifier: "ru_RU")
        
        let calendar = Calendar.current
        let today = Date()
        
        return (0..<7).map { offset in
            let date = calendar.date(byAdding: .day, value: offset - 6, to: today)!
            return formatter.string(from: date)
        }
    }
    
    // MARK: - Actions
    
    @objc private func periodTapped(_ sender: UIButton) {
        guard let period = periodButtons.first(where: { $0.value == sender })?.key else { return }
        
        selectedPeriod = period
        updatePeriodButtonsAppearance()
        
        switch period {
        case .day:
            currentPeriod = .day
        case .week:
            currentPeriod = .week
        case .month:
            currentPeriod = .month
        }
        
        bindStatistics()
    }
    
    @objc private func agePeriodTapped(_ sender: UIButton) {
        guard let agePeriod = agePeriodButtons.first(where: { $0.value == sender })?.key else { return }
        selectedAgePeriod = agePeriod
        updateAgePeriodButtonsAppearance()
    }
}

// MARK: - Setup

private extension StatisticsViewController {
    
    func setupViews() {
        view.addSubview(scrollView)
        scrollView.addSubview(contentView)
        
        [
            titleLabel,
            visitorsTitleLabel,
            visitorsSummaryCardView,
            periodButtonStackView,
            visitorsSummaryChartCardView,
            frequentVisitorsTitleLabel,
            frequentVisitorsCardView,
            genderAndAgeTitleLabel,
            agePeriodScrollView,
            genderAndAgeCardView,
            followersTitleLabel,
            followersCardView].forEach {
                contentView.addSubview($0)
            }
        
        [
            visitorsPreviewImageView,
            visitorsCountLabel,
            visitorsTrendArrowImageView,
            visitorsTrendLabel].forEach {
                visitorsSummaryCardView.addSubview($0)
            }
        
        visitorsSummaryChartCardView.addSubview(visitorsSummaryChartView)
        
        [genderPieChartView, legendStackView, genderSeparatorView, ageGroupsStackView]
            .forEach { genderAndAgeCardView.addSubview($0) }
        
        agePeriodScrollView.addSubview(agePeriodButtonStackView)
        
        [
            followersGainedChartImageView,
            followersLostChartImageView,
            followersGainedCountLabel,
            followersGainedArrowImageView,
            followersGainedDescriptionLabel,
            followersLostCountLabel,
            followersLostArrowImageView,
            followersLostDescriptionLabel,
            followersSeparatorView].forEach {
                followersCardView.addSubview($0)
            }
    }
    
    func setupPeriodButtons() {
        Period.allCases.forEach { period in
            let button = makePeriodButton(for: period)
            periodButtons[period] = button
            periodButtonStackView.addArrangedSubview(button)
        }
        updatePeriodButtonsAppearance()
    }
    
    func setupAgePeriodButtons() {
        AgePeriod.allCases.forEach { period in
            let button = makeAgePeriodButton(for: period)
            agePeriodButtons[period] = button
            agePeriodButtonStackView.addArrangedSubview(button)
        }
        updateAgePeriodButtonsAppearance()
    }
    
    func updatePeriodButtonsAppearance() {
        periodButtons.forEach { period, button in
            let isSelected = (period == selectedPeriod)
            button.backgroundColor = isSelected
                ? .systemRed
                : UIColor(white: 0.95, alpha: 1.0)
            button.setTitleColor(isSelected ? .white : .black, for: .normal)
        }
    }
    
    func updateAgePeriodButtonsAppearance() {
        agePeriodButtons.forEach { period, button in
            let isSelected = (period == selectedAgePeriod)
            button.backgroundColor = isSelected
                ? .systemRed
                : UIColor(white: 0.95, alpha: 1.0)
            button.setTitleColor(isSelected ? .white : .black, for: .normal)
        }
    }
    
    func makePeriodButton(for period: Period) -> UIButton {
        let button = UIButton(type: .system)
        button.setTitle(title(for: period), for: .normal)
        button.titleLabel?.font = .systemFont(ofSize: 16, weight: .medium)
        button.layer.cornerRadius = 16
        button.clipsToBounds = true
        button.heightAnchor.constraint(equalToConstant: 32).isActive = true
        
        switch period {
        case .day:
            button.widthAnchor.constraint(equalToConstant: 89).isActive = true
        case .week:
            button.widthAnchor.constraint(equalToConstant: 114).isActive = true
        case .month:
            button.widthAnchor.constraint(equalToConstant: 116).isActive = true
        }
        
        button.addTarget(self, action: #selector(periodTapped(_:)), for: .touchUpInside)
        return button
    }
    
    func makeAgePeriodButton(for period: AgePeriod) -> UIButton {
        let button = UIButton(type: .system)
        button.setTitle(ageTitle(for: period), for: .normal)
        button.titleLabel?.font = .systemFont(ofSize: 16, weight: .medium)
        button.layer.cornerRadius = 16
        button.clipsToBounds = true
        button.heightAnchor.constraint(equalToConstant: 32).isActive = true
        
        switch period {
        case .today:
            button.widthAnchor.constraint(equalToConstant: 91).isActive = true
        case .week:
            button.widthAnchor.constraint(equalToConstant: 84).isActive = true
        case .month:
            button.widthAnchor.constraint(equalToConstant: 78).isActive = true
        case .allTime:
            button.widthAnchor.constraint(equalToConstant: 104).isActive = true
        }
        
        button.addTarget(self, action: #selector(agePeriodTapped(_:)), for: .touchUpInside)
        return button
    }
    
    func title(for period: Period) -> String {
        switch period {
        case .day:   return "По дням"
        case .week:  return "По неделям"
        case .month: return "По месяцам"
        }
    }
    
    func ageTitle(for period: AgePeriod) -> String {
        switch period {
        case .today:   return "Сегодня"
        case .week:    return "Неделя"
        case .month:   return "Месяц"
        case .allTime: return "Всё время"
        }
    }
}

// MARK: - View Factories

private extension StatisticsViewController {
    
    func makeFrequentVisitorRow(visitor: ProfileVisitor) -> UIView {
        let containerView = UIView()
        
        let avatarImageView = UIImageView()
        avatarImageView.tag = 1
        avatarImageView.backgroundColor = .systemGray6
        avatarImageView.layer.cornerRadius = 18
        avatarImageView.layer.masksToBounds = true
        avatarImageView.contentMode = .scaleAspectFill
        
        let initialsLabel = UILabel()
        initialsLabel.tag = 2
        initialsLabel.text = String(visitor.name.prefix(1)).uppercased()
        initialsLabel.textAlignment = .center
        initialsLabel.textColor = .darkGray
        initialsLabel.font = .systemFont(ofSize: 16, weight: .medium)
        
        let nameLabel = UILabel()
        nameLabel.tag = 3
        nameLabel.text = "\(visitor.name), \(visitor.age)"
        nameLabel.font = .systemFont(ofSize: 14, weight: .medium)
        nameLabel.textColor = .label
        
        let arrowImageView = UIImageView(image: UIImage(resource: .arrowRight))
        arrowImageView.tag = 4
        
        let onlineDotView = UIImageView(image: UIImage(resource: .onlineMark))
        onlineDotView.tag = 5
        onlineDotView.isHidden = !visitor.isOnline
        
        let separatorView = UIView()
        separatorView.tag = 6
        separatorView.backgroundColor = .sep
        
        containerView.addSubview(avatarImageView)
        avatarImageView.addSubview(initialsLabel)
        containerView.addSubview(onlineDotView)
        containerView.addSubview(nameLabel)
        containerView.addSubview(arrowImageView)
        containerView.addSubview(separatorView)
        
        loadAvatar(for: visitor, into: avatarImageView, placeholderLabel: initialsLabel)
        
        return containerView
    }
    
    func makeLegendRow(title: String, percent: Int, color: UIColor) -> UIView {
        let colorCircleView = UIView()
        colorCircleView.backgroundColor = color
        colorCircleView.layer.cornerRadius = 5
        colorCircleView.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            colorCircleView.widthAnchor.constraint(equalToConstant: 10),
            colorCircleView.heightAnchor.constraint(equalToConstant: 10)
        ])
        
        let titleLabel = UILabel()
        titleLabel.text = "\(title) \(percent)%"
        titleLabel.font = .systemFont(ofSize: 13, weight: .medium)
        
        let innerStack = UIStackView(arrangedSubviews: [colorCircleView, titleLabel])
        innerStack.axis = .horizontal
        innerStack.spacing = 10
        innerStack.alignment = .center

        let container = UIView()
        container.addSubview(innerStack)
        
        innerStack.translatesAutoresizingMaskIntoConstraints = false
        NSLayoutConstraint.activate([
            innerStack.topAnchor.constraint(equalTo: container.topAnchor, constant: 2),
            innerStack.bottomAnchor.constraint(equalTo: container.bottomAnchor, constant: -2),
            innerStack.leadingAnchor.constraint(equalTo: container.leadingAnchor, constant: 6),
            innerStack.trailingAnchor.constraint(equalTo: container.trailingAnchor, constant: -6)
        ])

        return container
    }
    
    func makeAgeGroupRow(range: String, malePercent: Int, femalePercent: Int) -> UIView {
        let rangeLabel = UILabel()
        rangeLabel.text = range
        rangeLabel.font = .systemFont(ofSize: 14, weight: .medium)
        rangeLabel.widthAnchor.constraint(equalToConstant: 52).isActive = true
        
        func makeBarRow(color: UIColor, percent: Int) -> UIStackView {
            let barView = UIView()
            barView.backgroundColor = color
            barView.layer.cornerRadius = 3
            barView.translatesAutoresizingMaskIntoConstraints = false
            barView.heightAnchor.constraint(equalToConstant: 6).isActive = true
            
            let scale: CGFloat = 2
            barView.widthAnchor.constraint(equalToConstant: CGFloat(max(percent, 3)) * scale).isActive = true
            
            let percentLabel = UILabel()
            percentLabel.text = "\(percent)%"
            percentLabel.font = .systemFont(ofSize: 10)
            percentLabel.heightAnchor.constraint(equalToConstant: 11).isActive = true
            
            let stackView = UIStackView(arrangedSubviews: [barView, percentLabel])
            stackView.axis = .horizontal
            stackView.spacing = 8
            stackView.alignment = .center
            return stackView
        }
        
        let maleRow = makeBarRow(color: .systemRed, percent: malePercent)
        let femaleRow = makeBarRow(color: .systemOrange, percent: femalePercent)
        
        let rightStackView = UIStackView(arrangedSubviews: [maleRow, femaleRow])
        rightStackView.axis = .vertical
        rightStackView.spacing = 5
        rightStackView.alignment = .leading
        
        let horizontalStackView = UIStackView(arrangedSubviews: [rangeLabel, rightStackView])
        horizontalStackView.axis = .horizontal
        horizontalStackView.spacing = 24
        horizontalStackView.alignment = .center
        
        return horizontalStackView
    }
}

private extension StatisticsViewController {
    
    func setupRefreshControlBinding() {
        refreshControl.tintColor = .lightGray
        
        refreshControl.rx.controlEvent(.valueChanged)
            .flatMapLatest { [weak self] _ -> Observable<StatisticsSnapshot> in
                guard let self else { return .empty() }
                return self.repository.refreshStatistics(for: self.currentPeriod)
            }
            .observe(on: MainScheduler.instance)
            .subscribe(
                onNext: { [weak self] snapshot in
                    guard let self = self else { return }
                    self.render(snapshot)
                    self.refreshControl.endRefreshing()
                },
                onError: { [weak self] _ in
                    guard let self = self else { return }
                    self.refreshControl.endRefreshing()
                }
            )
            .disposed(by: disposeBag)
    }
}
