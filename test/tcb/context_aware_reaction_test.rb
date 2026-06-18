# frozen_string_literal: true

require_relative "../test_helper"

module TCB
  class ContextAwareReactionTest < Minitest::Test
    include TCB::MinitestHelpers

    RECEIVED = []

    # --- Events ---
    module Sales
      OrderPlaced = Data.define(:order_id, :customer)
      PlaceOrder  = Data.define(:order_id, :customer) do
        def validate! = nil
      end
    end

    # --- Aggregate ---
    class SalesOrder
      include TCB::RecordsEvents
      def place(order_id:, customer:) = record Sales::OrderPlaced.new(order_id:, customer:)
    end

    # --- Handlers ---
    class PlaceOrderHandler
      def call(command)
        order  = SalesOrder.new
        events = TCB.record(events_from: [order]) do
          order.place(order_id: command.order_id, customer: command.customer)
        end
        TCB.publish(*events)
      end
    end

    class ProjectSubscription
      def call(envelope)
        RECEIVED << envelope
      end
    end

    # --- Domain modules ---
    module Sales
      include TCB::Domain

      persist events(OrderPlaced, stream_id_from_event: :order_id)
      handle PlaceOrder, with(PlaceOrderHandler)
      on OrderPlaced, react_with(ProjectSubscription, receives: :envelope)
    end

    # --- Setup ---
    def setup
      RECEIVED.clear

      TCB.domain_modules = [Sales]
      TCB.configure do |c|
        c.event_bus   = TCB::EventBus.new(sync: true)
        c.event_store = TCB::EventStore::InMemory.new
      end
    end

    def teardown
      TCB.reset!
    end

    def test_envelope_handler_receives_full_envelope
      correlation_id = TCB.dispatch(Sales::PlaceOrder.new(order_id: 1, customer: "Alice"))

      envelope = RECEIVED.first
      assert_instance_of TCB::Envelope, envelope
      assert_equal 1, envelope.event.order_id
      assert_equal correlation_id, envelope.correlation_id
      refute_nil envelope.event_id
    end
  end
end
