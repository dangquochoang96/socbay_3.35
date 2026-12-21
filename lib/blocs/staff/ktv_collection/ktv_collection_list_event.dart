abstract class KtvCollectionListEvent {}

class KtvCollectionListStartedEvent extends KtvCollectionListEvent {}

class KtvCollectionListRefreshEvent extends KtvCollectionListEvent {}

class KtvCollectionListTabChangedEvent extends KtvCollectionListEvent {
  final String tab;
  KtvCollectionListTabChangedEvent(this.tab);
}

class KtvCollectionListSearchChangedEvent extends KtvCollectionListEvent {
  final String search;
  KtvCollectionListSearchChangedEvent(this.search);
}

class KtvCollectionListLoadMoreEvent extends KtvCollectionListEvent {}
