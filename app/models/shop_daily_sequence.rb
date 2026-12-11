# 门店当日取餐号的发号器。
#
# 不用 MAX(pickup_no)+1：并发下单会读到同一个 MAX，撞号且事后无法修复。
# 这里一行对应「某店某天」，行锁内自增，天然串行；首次创建靠唯一索引兜住并发。
class ShopDailySequence < ApplicationRecord
  belongs_to :shop

  validates :biz_date, presence: { message: "不能为空" }
  validates :last_no, numericality: { only_integer: true, greater_than_or_equal_to: 0,
                                      message: "必须是不小于 0 的整数" }

  class << self
    # 返回该门店当天的下一个号。date 用业务时区（Asia/Shanghai）的日期，
    # 否则凌晨下单会发成"昨天"的号。
    def next_no!(shop_id, date = Date.current)
      sequence = find_or_create_with_retry(shop_id, date)

      sequence.with_lock do
        sequence.update!(last_no: sequence.last_no + 1)
        sequence.last_no
      end
    end

    private
      # 首次建行时两个并发请求会同时判为 new_record，后写的撞唯一索引；
      # 撞了就重新取一次，走自增分支。
      def find_or_create_with_retry(shop_id, date, attempts = 0)
        find_or_create_by!(shop_id: shop_id, biz_date: date)
      rescue ActiveRecord::RecordNotUnique
        attempts += 1
        retry if attempts < 3
        raise
      end
  end
end
