import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_screenutil/flutter_screenutil.dart';
import 'package:go_router/go_router.dart';
import '../../../../core/constants/app_colors.dart';
import '../../../../core/constants/app_sizes.dart';
import '../../../../core/routes/app_router.dart';
import '../../../../core/widgets/text/text_widgets.dart';
import '../../../search/domain/models/artisan_filters.dart';
import '../../../search/presentation/providers/search_artisans_by_query_provider.dart';
import '../../../search/presentation/widgets/artisan_filter_bar.dart';
import '../widgets/artisan_result_card.dart';
import '../../../search/presentation/providers/search_history_provider.dart';
import '../pick_service_location.dart';
import '../../../../core/network/dio_error_mapper.dart';

class SearchResultPage extends ConsumerStatefulWidget {
  final String query;

  /// Set when the customer came from "Schedule Service": picking an artisan
  /// opens the scheduling form directly.
  final bool scheduleMode;

  const SearchResultPage({
    super.key,
    required this.query,
    this.scheduleMode = false,
  });

  @override
  ConsumerState<SearchResultPage> createState() => _SearchResultPageState();
}

class _SearchResultPageState extends ConsumerState<SearchResultPage> {
  ArtisanFilters _filters = const ArtisanFilters();

  ArtisanQuery get _searchInput => (query: widget.query, filters: _filters);

  Future<void> _onRefresh() =>
      ref.refresh(searchArtisansByQueryProvider(_searchInput).future);

  @override
  Widget build(BuildContext context) {
    final locationLabel = watchServiceLocationLabel(ref);
    final searchInput = _searchInput;
    final artisansAsync = ref.watch(searchArtisansByQueryProvider(searchInput));

    return Scaffold(
      backgroundColor: AppColors.surface,
      body: SafeArea(
        child: Column(
          children: [
            // Top bar with back button, search query, and search icon
            Padding(
              padding: EdgeInsets.all(AppSizes.spacing),
              child: Row(
                children: [
                  // Back Button
                  SizedBox(
                    width: 32.w,
                    child: GestureDetector(
                      onTap: () => context.pop(),
                      child: Icon(
                        Icons.arrow_back,
                        size: 24.r,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),

                  // Search Query Text
                  Expanded(
                    child: Padding(
                      padding: EdgeInsets.symmetric(horizontal: 8.w),
                      child: HeaderText(
                        widget.query,
                        size: HeaderSize.h4,
                        textAlign: TextAlign.center,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                      ),
                    ),
                  ),

                  // Search Icon
                  SizedBox(
                    width: 32.w,
                    child: GestureDetector(
                      onTap: () {
                        ref
                            .read(searchHistoryProvider.notifier)
                            .addSearch(widget.query);
                      },
                      child: Icon(
                        Icons.search,
                        size: 24.r,
                        color: AppColors.textPrimary,
                      ),
                    ),
                  ),
                ],
              ),
            ),

            // Location Section
            Padding(
              padding: EdgeInsets.symmetric(horizontal: AppSizes.spacing),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Row(
                    children: [
                      Icon(
                        Icons.location_on_outlined,
                        size: 16.r,
                        color: AppColors.textSecondary,
                      ),
                      SizedBox(width: 4.w),
                      Expanded(
                        child: BodyText(
                          locationLabel,
                          size: BodySize.small,
                          color: AppColors.textSecondary,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                    ],
                  ),
                  SizedBox(height: 4.h),
                  GestureDetector(
                    onTap: () => pickServiceLocation(context, ref),
                    child: const BodyText(
                      'Edit service location',
                      size: BodySize.small,
                      color: AppColors.primary,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  SizedBox(height: 8.h),
                  ArtisanFilterBar(
                    filters: _filters,
                    onChanged: (filters) => setState(() => _filters = filters),
                  ),
                  if (widget.scheduleMode) ...[
                    SizedBox(height: 4.h),
                    const BodyText(
                      'Pick an artisan to schedule your service with.',
                      size: BodySize.small,
                      color: AppColors.textSecondary,
                    ),
                  ],
                ],
              ),
            ),
            SizedBox(height: AppSizes.spacing),

            // Content
            Expanded(
              child: RefreshIndicator(
                onRefresh: _onRefresh,
                child: artisansAsync.when(
                  data: (artisans) {
                    if (artisans.isEmpty) {
                      return ListView(
                        physics: const AlwaysScrollableScrollPhysics(),
                        padding: EdgeInsets.symmetric(
                          horizontal: AppSizes.spacing,
                        ),
                        children: [
                          SizedBox(height: 120.h),
                          Icon(
                            Icons.person_search,
                            size: 50.r,
                            color: AppColors.textSecondary,
                          ),
                          SizedBox(height: 8.h),
                          BodyText(
                            _filters.activeCount == 0
                                ? 'No artisans found for "${widget.query}"'
                                : 'No artisans match these filters',
                            size: BodySize.medium,
                            color: AppColors.textSecondary,
                            textAlign: TextAlign.center,
                          ),
                          if (_filters.activeCount > 0)
                            TextButton(
                              onPressed: () => setState(
                                () => _filters = const ArtisanFilters(),
                              ),
                              child: const Text('Clear filters'),
                            ),
                        ],
                      );
                    }

                    return ListView(
                      physics: const AlwaysScrollableScrollPhysics(),
                      padding: EdgeInsets.fromLTRB(
                        AppSizes.spacing,
                        0,
                        AppSizes.spacing,
                        AppSizes.spacingLarge,
                      ),
                      children: [
                        const BodyText(
                          'Artisans near you',
                          size: BodySize.medium,
                          fontWeight: FontWeight.bold,
                        ),
                        SizedBox(height: AppSizes.spacing),
                        ...artisans.map((result) {
                          final artisan = result.withPreferredServiceFromQuery(
                            widget.query,
                          );
                          return ArtisanResultCard(
                            key: ValueKey(artisan.id),
                            artisan: artisan,
                            distance: artisan.distanceKm != null
                                ? '${artisan.distanceKm!.toStringAsFixed(1)} km away'
                                : null,
                            onTap: widget.scheduleMode
                                ? () => context.push(
                                    AppRoutes.scheduleService,
                                    extra: artisan,
                                  )
                                : null,
                          );
                        }),
                      ],
                    );
                  },
                  loading: () => ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    children: const [
                      SizedBox(height: 240),
                      Center(child: CircularProgressIndicator()),
                    ],
                  ),
                  error: (error, _) => ListView(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: EdgeInsets.all(AppSizes.spacing),
                    children: [
                      SizedBox(height: 120.h),
                      Icon(
                        Icons.error_outline,
                        size: 44.r,
                        color: AppColors.error,
                      ),
                      SizedBox(height: 10.h),
                      BodyText(
                        'Failed to load artisans',
                        size: BodySize.medium,
                        color: AppColors.error,
                        textAlign: TextAlign.center,
                      ),
                      SizedBox(height: 4.h),
                      BodyText(
                        userMessage(error),
                        size: BodySize.small,
                        color: AppColors.textSecondary,
                        textAlign: TextAlign.center,
                      ),
                      SizedBox(height: 8.h),
                      TextButton(
                        onPressed: () => ref.invalidate(
                          searchArtisansByQueryProvider(searchInput),
                        ),
                        child: const Text('Retry'),
                      ),
                    ],
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
