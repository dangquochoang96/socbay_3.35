abstract class HistoryidCScreenEvent {
  const HistoryidCScreenEvent();
}

class HistoryidCScreenStartedEvent extends HistoryidCScreenEvent {}

class HistotyiDCScreenStartEvent extends HistoryidCScreenEvent {}

class HistoryidCScreenTabPressEvent extends HistoryidCScreenEvent {
  final int index;
  final String? search;
  final String? address;
  final String? productName;
  final String? lastReplaceDateFrom;
  final String? lastReplaceDateTo;
  final String? sortLastReplaceDate;

  HistoryidCScreenTabPressEvent(
    this.index, {
    this.search,
    this.address,
    this.productName,
    this.lastReplaceDateFrom,
    this.lastReplaceDateTo,
    this.sortLastReplaceDate,
  });
}

class BookingDeleteidCTaskEvent extends HistoryidCScreenEvent {
  final int taskId;
  final String name;
  final String des;
  BookingDeleteidCTaskEvent(this.taskId, this.name, this.des);
}
