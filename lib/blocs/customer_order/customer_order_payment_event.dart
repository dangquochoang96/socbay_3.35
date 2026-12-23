abstract class CustomerOrderPaymentEvent {
  const CustomerOrderPaymentEvent();
}

class CustomerOrderPaymentStartEvent extends CustomerOrderPaymentEvent {
  final bool isRefresh;
  final int? customerId;

  const CustomerOrderPaymentStartEvent({
    this.isRefresh = false,
    this.customerId,
  });
}

class CustomerOrderPaymentLoadMoreEvent extends CustomerOrderPaymentEvent {
  const CustomerOrderPaymentLoadMoreEvent();
}

class CustomerOrderPaymentStatusChangedEvent extends CustomerOrderPaymentEvent {
  final String status;

  const CustomerOrderPaymentStatusChangedEvent(this.status);
}

class CustomerOrderPaymentBillTypeChangedEvent
    extends CustomerOrderPaymentEvent {
  final String billType;

  const CustomerOrderPaymentBillTypeChangedEvent(this.billType);
}

class CustomerOrderPaymentSearchChangedEvent extends CustomerOrderPaymentEvent {
  final String search;

  const CustomerOrderPaymentSearchChangedEvent(this.search);
}

class CustomerOrderPaymentDateRangeChangedEvent
    extends CustomerOrderPaymentEvent {
  final String? startDate;
  final String? endDate;

  const CustomerOrderPaymentDateRangeChangedEvent({
    this.startDate,
    this.endDate,
  });
}

class CustomerOrderPaymentClearFiltersEvent extends CustomerOrderPaymentEvent {
  const CustomerOrderPaymentClearFiltersEvent();
}
