class Page
  SIZE = 50

  attr_reader :number, :per_page

  delegate :each, :empty?, :any?, :size, to: :records

  def initialize(scope, number, per_page: SIZE)
    @scope = scope
    @number = [number.to_i, 1].max
    @per_page = per_page
  end

  def records
    @records ||= @scope.offset((number - 1) * per_page).limit(per_page).to_a
  end

  def next?
    @scope.offset(number * per_page).exists?
  end

  def previous?
    number > 1
  end
end
