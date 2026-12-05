import 'package:flutter/material.dart';
import 'package:flutter_svg/flutter_svg.dart';

import '../../models/product.dart';
import '../../viewmodels/cart_view_model.dart';
import '../../services/pharma_service.dart';
import '../../viewmodels/catalog_view_model.dart';
import '../../theme/app_theme.dart';
import '../../widgets/category_card.dart';
import '../../widgets/account_navigation.dart';
import '../../widgets/client_avatar.dart';
import '../../widgets/pharma_logo.dart';
import '../../widgets/product_card.dart';
import '../../widgets/cart_navigation.dart';
import '../../widgets/section_header.dart';
import 'catalog_screen.dart';
import 'product_detail_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  void _openCatalog(
    BuildContext context, [
    ProductCategory? category,
    String? categoryId,
  ]) {
    final openAccount = AccountNavigation.of(context);
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (routeContext) => AccountNavigation(
          onOpenAccount: () {
            Navigator.of(routeContext).pop();
            openAccount?.call();
          },
          child: CatalogScreen(
            onOpenCart: CartNavigation.of(context),
            initialCategory: category,
            initialCategoryId: categoryId,
          ),
        ),
      ),
    );
  }

  void _openProduct(BuildContext context, Product product) {
    Navigator.of(context).push(
      MaterialPageRoute(
        builder: (_) => ProductDetailScreen(
          product: product,
          onOpenCart: CartNavigation.of(context),
        ),
      ),
    );
  }

  void _addToCart(BuildContext context, Product product) {
    if (CartViewModel.instance.quantityFor(product) > 0) {
      CartNavigation.of(context)?.call();
      return;
    }
    final added = CartViewModel.instance.add(product);
    final message = added
        ? '${product.name} se agregó al carrito.'
        : product.isAvailable
        ? 'No hay más unidades disponibles de ${product.name}.'
        : '${product.name} no tiene stock disponible.';

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(message)));
  }

  @override
  Widget build(BuildContext context) {
    final vm = CatalogViewModel.instance;
    return ListenableBuilder(
      listenable: Listenable.merge([
        PharmaService.instance,
        vm,
        CartViewModel.instance,
      ]),
      builder: (context, _) {
        final pharmacy = PharmaService.instance.pharmacy;
        final remote = PharmaService.instance.usesFirebase;
        final textScaler = MediaQuery.textScalerOf(context);
        final categoryHeight = 82 + textScaler.scale(37);
        final categoryWidth = textScaler.scale(110).clamp(124.0, 220.0);
        final featured = remote
            ? vm.featuredProducts
            : PharmaService.instance.featuredProducts;

        return Scaffold(
          body: SafeArea(
            bottom: false,
            child: CustomScrollView(
              slivers: [
                SliverList.list(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 8, 20, 0),
                      child: Row(
                        children: const [
                          Expanded(
                            child: Align(
                              alignment: Alignment.centerLeft,
                              child: PharmaLogo(height: 46),
                            ),
                          ),
                          SizedBox(width: 12),
                          ClientAvatar(),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            'Hola, ${pharmacy.firstName}',
                            style: AppText.muted.copyWith(
                              fontSize: 12,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            pharmacy.commercialName,
                            style: AppText.h1.copyWith(fontSize: 24),
                          ),
                        ],
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 16, 20, 0),
                      child: Material(
                        color: AppColors.surface,
                        borderRadius: BorderRadius.circular(12),
                        clipBehavior: Clip.antiAlias,
                        child: InkWell(
                          onTap: () => _openCatalog(context),
                          child: Container(
                            constraints: const BoxConstraints(minHeight: 48),
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              borderRadius: BorderRadius.circular(12),
                              border: Border.all(color: AppColors.border),
                            ),
                            child: Row(
                              children: const [
                                Icon(
                                  Icons.search_rounded,
                                  size: 20,
                                  color: AppColors.muted,
                                ),
                                SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    '¿Qué necesita tu laboratorio?',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: AppColors.muted,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                        ),
                      ),
                    ),
                    _PromoBanner(onExplore: () => _openCatalog(context)),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
                      child: SectionHeader(
                        title: 'Categorías',
                        trailingLabel: 'Ver todas',
                        onTrailingTap: () => _openCatalog(context),
                      ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                      child: remote
                          ? SizedBox(
                              height: categoryHeight,
                              child: ListView.separated(
                                scrollDirection: Axis.horizontal,
                                itemCount: vm.categories.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(width: 10),
                                itemBuilder: (context, index) {
                                  final item = vm.categories[index];
                                  return SizedBox(
                                    width: categoryWidth,
                                    child: CategoryCard(
                                      category: item.visualCategory,
                                      labelOverride: item.name,
                                      onTap: () =>
                                          _openCatalog(context, null, item.id),
                                    ),
                                  );
                                },
                              ),
                            )
                          : SizedBox(
                              height: categoryHeight,
                              child: ListView.separated(
                                scrollDirection: Axis.horizontal,
                                itemCount: ProductCategory.values.length,
                                separatorBuilder: (_, _) =>
                                    const SizedBox(width: 10),
                                itemBuilder: (context, index) {
                                  final category =
                                      ProductCategory.values[index];
                                  return SizedBox(
                                    width: categoryWidth,
                                    child: CategoryCard(
                                      category: category,
                                      onTap: () =>
                                          _openCatalog(context, category),
                                    ),
                                  );
                                },
                              ),
                            ),
                    ),
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 26, 20, 0),
                      child: SectionHeader(
                        title: 'Productos destacados',
                        caption: '${featured.length} productos',
                      ),
                    ),
                    if (remote && vm.loading)
                      const Padding(
                        padding: EdgeInsets.all(22),
                        child: Center(child: CircularProgressIndicator()),
                      )
                    else if (remote && vm.error != null)
                      Padding(
                        padding: const EdgeInsets.all(22),
                        child: Text(vm.error!, textAlign: TextAlign.center),
                      )
                    else if (featured.isEmpty)
                      const Padding(
                        padding: EdgeInsets.all(22),
                        child: Text('No hay productos disponibles por ahora.'),
                      ),
                  ],
                ),
                if (!(remote && (vm.loading || vm.error != null)) &&
                    featured.isNotEmpty)
                  SliverPadding(
                    padding: const EdgeInsets.fromLTRB(20, 12, 20, 0),
                    sliver: SliverProductGrid(
                      itemCount: featured.length,
                      itemBuilder: (context, index) {
                        final product = featured[index];
                        return ProductCard(
                          product: product,
                          inCart:
                              CartViewModel.instance.quantityFor(product) > 0,
                          onViewCart: CartNavigation.of(context),
                          onTap: () => _openProduct(context, product),
                          onAdd: () => _addToCart(context, product),
                        );
                      },
                    ),
                  ),
                SliverList.list(
                  children: [
                    Padding(
                      padding: const EdgeInsets.fromLTRB(20, 24, 20, 0),
                      child: _QualityNote(remote: remote),
                    ),
                    const SizedBox(height: 28),
                  ],
                ),
              ],
            ),
          ),
        );
      },
    );
  }
}

class _PromoBanner extends StatelessWidget {
  const _PromoBanner({required this.onExplore});

  final VoidCallback onExplore;

  @override
  Widget build(BuildContext context) {
    final illustration = SizedBox(
      width: 76,
      height: 66,
      child: SvgPicture.asset(
        'assets/images/products/microscopio.svg',
        excludeFromSemantics: true,
      ),
    );
    final content = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text('Insumos para tu laboratorio', style: AppText.h2),
        const SizedBox(height: 6),
        const Text(
          'Encuentra reactivos, equipos y material clínico.',
          style: AppText.muted,
        ),
        const SizedBox(height: 10),
        FilledButton(
          onPressed: onExplore,
          style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
          child: const Text('Explorar catálogo'),
        ),
      ],
    );
    return Container(
      margin: const EdgeInsets.fromLTRB(20, 16, 20, 0),
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [AppColors.mint, AppColors.brandGreenTint],
        ),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: AppColors.border),
      ),
      child: LayoutBuilder(
        builder: (context, constraints) {
          final textWidth = MediaQuery.textScalerOf(context).scale(16) * 12;
          return constraints.maxWidth >= textWidth + 88
              ? Row(
                  children: [
                    Expanded(child: content),
                    const SizedBox(width: 12),
                    illustration,
                  ],
                )
              : Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [illustration, const SizedBox(height: 8), content],
                );
        },
      ),
    );
  }
}

class _QualityNote extends StatelessWidget {
  const _QualityNote({required this.remote});

  final bool remote;

  @override
  Widget build(BuildContext context) {
    return Column(
      children: [
        const Row(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.verified_user_outlined,
              size: 14,
              color: AppColors.primary,
            ),
            SizedBox(width: 6),
            Flexible(
              child: Text(
                'Productos de calidad · Atención en Bolivia',
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 10.5, color: AppColors.muted),
              ),
            ),
          ],
        ),
        if (!remote) ...[
          const SizedBox(height: 5),
          const Text(
            'Precios y existencias de demostración.',
            textAlign: TextAlign.center,
            style: AppText.meta,
          ),
        ],
      ],
    );
  }
}
