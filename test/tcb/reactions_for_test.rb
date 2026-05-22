# frozen_string_literal: true

require_relative "../test_helper"

module TCB
  class ReactionsForTest < Minitest::Test

    module Sales
      include TCB::Domain
      OrderPlaced = Data.define(:order_id)
    end

    module Warehouse
      include TCB::Domain
      StockReserved = Data.define(:order_id)
      ReserveStock  = Class.new { def call(e) = nil }
      on Sales::OrderPlaced, react_with(ReserveStock)
    end

    module Notifications
      include TCB::HandlesEvents
      CustomerNotified = Data.define(:order_id)
      NotifyCustomer   = Class.new { def call(e) = nil }
      on Warehouse::StockReserved, react_with(NotifyCustomer)
    end

    def setup
      TCB.domain_modules = [Sales, Warehouse, Notifications]
      TCB.configure { |c| c.event_bus = TCB::EventBus.new(sync: true) }
    end

    def teardown
      TCB.reset!
    end

    def test_reactions_for_returns_all_handlers_across_the_full_chain
      assert_equal [Warehouse::ReserveStock],      TCB.reactions_for(Sales::OrderPlaced)
      assert_equal [Notifications::NotifyCustomer], TCB.reactions_for(Warehouse::StockReserved)
      assert_empty                                  TCB.reactions_for(Notifications::CustomerNotified)
    end

  end
end
