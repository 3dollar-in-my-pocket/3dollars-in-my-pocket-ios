import UIKit
import Combine

open class BaseTableViewCell: UITableViewCell {
    public var cancellables = Set<AnyCancellable>()

    public override init(style: UITableViewCell.CellStyle, reuseIdentifier: String?) {
        super.init(style: style, reuseIdentifier: reuseIdentifier)

        setup()
        bindConstraints()
    }

    public required init?(coder: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    open override func prepareForReuse() {
        super.prepareForReuse()

        cancellables = Set<AnyCancellable>()
    }

    open func setup() { }

    open func bindConstraints() { }
}
