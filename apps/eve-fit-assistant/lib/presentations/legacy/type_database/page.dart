import "dart:async";

import "package:eve_fit_assistant/components/layout.dart";
import "package:eve_fit_assistant/components/list/eve_list_tile.dart";
import "package:eve_fit_assistant/components/list/eve_select_list.dart";
import "package:eve_fit_assistant/components/list/meta_filter_bar.dart";
import "package:eve_fit_assistant/components/list/search/type_search_field.dart";
import "package:eve_fit_assistant/components/list/search/type_searcher.dart";
import "package:eve_fit_assistant/components/skeleton.dart";
import "package:eve_fit_assistant/constant/assets.dart";
import "package:eve_fit_assistant/pages/item-detail/page.dart";
import "package:eve_fit_assistant/pages/type-list/controls.dart";
import "package:eve_fit_assistant/pages/type-list/type_database_controller.dart";
import "package:eve_fit_assistant/storage/repo/collection.dart";
import "package:eve_fit_assistant/storage/repo/data_readiness.dart";
import "package:eve_fit_assistant/storage/repo/localization_db.dart";
import "package:eve_fit_assistant/storage/setting/setting.dart";
import "package:eve_fit_assistant/utils/context.dart";
import "package:flutter/material.dart";
import "package:flutter_riverpod/flutter_riverpod.dart";

/// The original item database workflow, kept stable for the legacy presentation.
class LegacyTypeDatabasePage extends ConsumerStatefulWidget {
  const LegacyTypeDatabasePage({super.key});

  @override
  ConsumerState<LegacyTypeDatabasePage> createState() => _LegacyTypeDatabasePageState();
}

class _LegacyTypeDatabasePageState extends ConsumerState<LegacyTypeDatabasePage> {
  late final TypeDatabaseController _controller;

  @override
  void initState() {
    super.initState();
    _controller = TypeDatabaseController(
      readCollection: () => ref.read(repoCollectionProvider),
      openLocalizationDb: () => ref.read(localizationDbServiceProvider.future),
      readLocale: () => ref.read(localeProvider).name,
    )..addListener(_onControllerChanged);
  }

  void _onControllerChanged() {
    if (mounted) setState(() {});
  }

  @override
  void dispose() {
    _controller
      ..removeListener(_onControllerChanged)
      ..dispose();
    super.dispose();
  }

  Widget _buildBrowseMode(BuildContext context, RepoCollectionService collection) {
    final categoryId = _controller.categoryId;
    if (categoryId == null) {
      final categories = collection.getAllCategories().toList()
        ..sort((a, b) => a.categoryId.compareTo(b.categoryId));
      return ListView.builder(
        itemCount: categories.length,
        itemBuilder: (context, index) => CategoryListTile(
          categoryId: categories[index].categoryId,
          fallbackLeading: const Icon(Icons.list),
          onTap: () => _controller.setCategory(categories[index].categoryId),
        ),
      );
    }
    return EveSelectList(
      key: ValueKey(categoryId),
      root: EveSelectListRoot.category(categoryId: categoryId),
      validator: (node) => switch (node) {
        EveSelectListRootType(:final typeId) => switch (collection.getType(typeId)) {
          final type? => _controller.metaFilter.passes(type),
          _ => false,
        },
        _ => true,
      },
      shallPopToSelect: (node) => node is EveSelectListRootType,
      onSelect: (node) => switch (node) {
        EveSelectListRootType(:final typeId) => unawaited(
          showItemDetailPage(context, typeId: typeId),
        ),
        _ => null,
      },
    );
  }

  Widget _buildFlatMode(BuildContext context, RepoCollectionService collection) {
    if (_controller.awaitingSortNames) return const SelectListSkeleton();
    final types = _controller.sortedTypes(collection);
    if (types.isEmpty) {
      return Center(
        child: Padding(
          padding: const .symmetric(horizontal: 24),
          child: Text(
            context.l10n.typeSearchNoResults,
            style: context.theme.textTheme.titleMedium?.copyWith(
              color: context.theme.colorScheme.onSurfaceVariant,
            ),
            textAlign: TextAlign.center,
          ),
        ),
      );
    }
    return ListView.builder(
      itemCount: types.length,
      itemBuilder: (context, index) {
        final type = types[index];
        return TypeListTile(
          typeId: type.typeId,
          fallbackLeading: const Image(image: ImageAssets.unknownIcon, height: 32),
          onTap: () => unawaited(showItemDetailPage(context, typeId: type.typeId)),
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    ref.listen(localeProvider, (_, _) => _controller.refreshLocalizedNames());
    final collectionLoading = ref.watch(
      dataReadinessProvider.select((DataReadinessState s) => s is DataReadinessLoading),
    );
    final collection = ref.watch(repoCollectionProvider);
    if (collection == null) {
      return Layout(
        title: context.l10n.typeDatabaseTitle,
        child: collectionLoading ? const SelectListSkeleton() : const SizedBox.shrink(),
      );
    }
    _controller.ensureSortNameResolution();

    return Layout(
      title: context.l10n.typeDatabaseTitle,
      child: Column(
        children: [
          Padding(
            padding: const .fromLTRB(16, 8, 16, 4),
            child: EveTypeSearchField(
              searcher: LocalizationTypeSearcher.fromRef(ref).search,
              onResults: _controller.setSearchHits,
            ),
          ),
          Padding(
            padding: const .symmetric(horizontal: 16, vertical: 4),
            child: Row(
              children: [
                Expanded(
                  child: Align(
                    alignment: Alignment.centerLeft,
                    child: TypeDatabaseCategorySelector(
                      collection: collection,
                      categoryId: _controller.categoryId,
                      onChanged: _controller.setCategory,
                    ),
                  ),
                ),
                TypeDatabaseSortControls(
                  sortKey: _controller.sortKey,
                  direction: _controller.direction,
                  onSortKeySelected: _controller.setSortKey,
                  onDirectionToggle: _controller.toggleSortDirection,
                ),
              ],
            ),
          ),
          MetaFilterBar(filter: _controller.metaFilter, onChanged: _controller.setMetaFilter),
          Expanded(
            child: _controller.isFlatMode
                ? _buildFlatMode(context, collection)
                : _buildBrowseMode(context, collection),
          ),
        ],
      ),
    );
  }
}
