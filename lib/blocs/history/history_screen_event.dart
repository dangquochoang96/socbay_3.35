abstract class HistoryScreenEvent {
  const HistoryScreenEvent();
}

class HistoryScreenStartedEvent extends HistoryScreenEvent {}

class HistoryScreenTabPressEvent extends HistoryScreenEvent {
  final int index;
  final String? search;
  final String? address;
  final String? productName;
  final String? lastReplaceDateFrom;
  final String? lastReplaceDateTo;
  final String? sortLastReplaceDate;

  HistoryScreenTabPressEvent(
    this.index, {
    this.search,
    this.address,
    this.productName,
    this.lastReplaceDateFrom,
    this.lastReplaceDateTo,
    this.sortLastReplaceDate,
  });
}

class BookingDeleteTaskEvent extends HistoryScreenEvent {
  final int taskId;
  final String name;
  final String des;
  BookingDeleteTaskEvent(this.taskId, this.name, this.des);
}
