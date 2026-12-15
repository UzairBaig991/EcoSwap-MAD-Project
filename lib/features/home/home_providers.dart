import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../data/models/listing_model.dart';
import '../../data/providers.dart';

enum SortOption {
  newest('Newest first'),
  priceLow('Price: low to high'),
  popular('Most saved');

  final String label;
  const SortOption(this.label);
}

class HomeFilter {
  final String query;
  final String? category;
  final String? type;
  final SortOption sort;

  const HomeFilter({this.query = '', this.category, this.type, this.sort = SortOption.newest});

  bool get isFiltered => query.isNotEmpty || category != null || type != null;

  HomeFilter copyWith({
    String? query,
    String? Function()? category,
    String? Function()? type,
    SortOption? sort,
  }) {
    return HomeFilter(
      query: query ?? this.query,
      category: category != null ? category() : this.category,
      type: type != null ? type() : this.type,
      sort: sort ?? this.sort,
    );
  }
}

class HomeFilterNotifier extends Notifier<HomeFilter> {
  @override
  HomeFilter build() {
    // Start fresh when a different person signs in.
    ref.watch(currentUidProvider);
    return const HomeFilter();
  }

  void setQuery(String q) => state = state.copyWith(query: q.trim());
  void setCategory(String? c) => state = state.copyWith(category: () => c);
  void setType(String? t) => state = state.copyWith(type: () => t);
  void setSort(SortOption s) => state = state.copyWith(sort: s);
  void reset() => state = HomeFilter(sort: state.sort);
}

final homeFilterProvider = NotifierProvider<HomeFilterNotifier, HomeFilter>(HomeFilterNotifier.new);

/// The feed after search, filters and sorting are applied.
final filteredFeedProvider = Provider<AsyncValue<List<ListingModel>>>((ref) {
  final filter = ref.watch(homeFilterProvider);
  return ref.watch(feedProvider).whenData((items) {
    final q = filter.query.toLowerCase();
    final result = items.where((l) {
      if (filter.category != null && l.category != filter.category) return false;
      if (filter.type != null && l.type != filter.type) return false;
      if (q.isNotEmpty &&
          !l.title.toLowerCase().contains(q) &&
          !l.description.toLowerCase().contains(q) &&
          !l.address.toLowerCase().contains(q) &&
          !l.category.toLowerCase().contains(q)) {
        return false;
      }
      return true;
    }).toList();

    switch (filter.sort) {
      case SortOption.newest:
        break; // already ordered by the query
      case SortOption.priceLow:
        result.sort((a, b) => (a.price ?? 0).compareTo(b.price ?? 0));
      case SortOption.popular:
        result.sort((a, b) => b.favoriteCount.compareTo(a.favoriteCount));
    }
    // Available items before reserved ones.
    final active = result.where((l) => l.isActive);
    final reserved = result.where((l) => !l.isActive);
    return [...active, ...reserved];
  });
});
