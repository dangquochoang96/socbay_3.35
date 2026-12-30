abstract class HistoryidScreenEvent {
  const HistoryidScreenEvent();
}

class HistoryidScreenStartedEvent extends HistoryidScreenEvent {}

class HistoryidScreenTabPressEvent extends HistoryidScreenEvent {
  final int index;
  final String? search;
  final String? address;
  final String? productName;
  final String? lastReplaceDateFrom;
  final String? lastReplaceDateTo;
  final String? sortLastReplaceDate;

  HistoryidScreenTabPressEvent(
    this.index, {
    this.search,
    this.address,
    this.productName,
    this.lastReplaceDateFrom,
    this.lastReplaceDateTo,
    this.sortLastReplaceDate,
  });
}

class BookingDeleteidTaskEvent extends HistoryidScreenEvent {
  final int taskId;
  final String name;
  final String des;
  BookingDeleteidTaskEvent(this.taskId, this.name, this.des);
}
