abstract class HistoryScreenEvent {
  const HistoryScreenEvent();
}

class HistoryScreenStartedEvent extends HistoryScreenEvent {}

class HistoryScreenTabPressEvent extends HistoryScreenEvent {
  final int index;
  final String? search;
  HistoryScreenTabPressEvent(this.index, {this.search});
}

class BookingDeleteTaskEvent extends HistoryScreenEvent {
  final int taskId;
  final String name;
  final String des;
  BookingDeleteTaskEvent(this.taskId, this.name, this.des);
}
