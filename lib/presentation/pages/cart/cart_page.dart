import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:ratnesh_gold_app/app/routes/app_routes.dart';
import 'package:ratnesh_gold_app/core/constants/admin_constants.dart';
import 'package:ratnesh_gold_app/core/services/share_service.dart';
import 'package:ratnesh_gold_app/core/theme/app_colors.dart';
import 'package:ratnesh_gold_app/core/utils/formatters.dart';
import 'package:ratnesh_gold_app/core/widgets/nav_bar_spacer.dart';
import 'package:ratnesh_gold_app/core/widgets/pdf_loading_dialog.dart';
import 'package:ratnesh_gold_app/domain/entities/productModel.dart';
import 'package:ratnesh_gold_app/presentation/controllers/admin/GoldRateController.dart';
import 'package:ratnesh_gold_app/presentation/controllers/AuthController.dart';
import 'package:ratnesh_gold_app/presentation/controllers/cart_controller.dart';
import 'package:ratnesh_gold_app/presentation/controllers/navigation_controller.dart';
import 'package:ratnesh_gold_app/utils/ContextExtensions.dart';
import 'package:ratnesh_gold_app/utils/ToastUtil.dart';
import 'package:ratnesh_gold_app/utils/image_url_validator.dart';
import 'package:ratnesh_gold_app/utils/whatsapp_util.dart';
import 'package:share_plus/share_plus.dart';
import 'package:shimmer/shimmer.dart';

class CartPage extends StatefulWidget {
  const CartPage({super.key});

  @override
  State<CartPage> createState() => _CartPageState();
}

class _CartPageState extends State<CartPage> {
  final CartController cartController = Get.find<CartController>();

  bool get _isRetailer => Get.find<AuthController>().user?.isRetailer == true;

  double? _calculateItemPrice(ProductModel product) {
    final goldRate = Get.find<GoldRateController>().currentRate;
    if (goldRate == null || product.karigarNetWt == null) return null;
    return GoldRateController.calculatePrice(
      fineWeight: product.karigarNetWt ?? 0,
      ratePer10Gram: goldRate.rate,
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: AppColors.pageBg,
      appBar: AppBar(
        automaticallyImplyLeading: false,
        leading: Navigator.canPop(context)
            ? IconButton(
                icon: Icon(
                  Icons.arrow_back_ios_rounded,
                  color: context.colorPalette.goldDeep,
                ),
                onPressed: () => Navigator.pop(context),
              )
            : null,
        elevation: 0,
        backgroundColor: AppColors.pageBg,
        titleSpacing: context.getResponsiveSize(4),
        title: Text(
          'Cart',
          style: TextStyle(
            fontSize: context.getResponsiveSize(5.5),
            fontWeight: FontWeight.w700,
            color: AppColors.textDark,
          ),
        ),
        actions: [
          Obx(
            () => Padding(
              padding: EdgeInsets.only(right: context.getResponsiveSize(4)),
              child: Center(
                child: Text(
                  '${cartController.totalItems} item${cartController.totalItems != 1 ? 's' : ''}',
                  style: TextStyle(
                    fontSize: context.getResponsiveSize(4),
                    color: AppColors.textMuted,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
            ),
          ),
        ],
      ),
      body: Padding(
        padding: EdgeInsets.fromLTRB(
          context.getResponsiveSize(4),
          context.heightPercent(1),
          context.getResponsiveSize(4),
          Navigator.canPop(context)
              ? context.getResponsiveSize(4)
              : NavBarSpacer.heightOf(context),
        ),
        child: Column(
            children: [
              Expanded(
                child: Obx(() {
                  if (cartController.items.isEmpty) {
                    return _emptyCart(context);
                  }

                  final totalGrossWt = cartController.items.fold<double>(
                    0,
                    (sum, i) =>
                        sum + ((i.product.grossWeight ?? 0) * i.quantity),
                  );
                  final totalNetWt = cartController.items.fold<double>(
                    0,
                    (sum, i) =>
                        sum + ((i.product.karigarNetWt ?? 0) * i.quantity),
                  );
                  final hasGross = cartController.items
                      .any((i) => i.product.grossWeight != null);
                  final hasNet = cartController.items
                      .any((i) => i.product.karigarNetWt != null);

                  return ListView(
                    children: [
                      ...List.generate(cartController.items.length, (index) {
                        final item = cartController.items[index];
                        final imageURL = item.product.displayImageUrl;
                        final price = _calculateItemPrice(item.product);

                        return Dismissible(
                          key: ValueKey(item.product.id),
                          direction: DismissDirection.endToStart,
                          onDismissed: (_) {
                            cartController.removeFromCart(item.product.id);
                          },
                          background: Container(
                            margin: EdgeInsets.only(
                              bottom: context.heightPercent(0.8),
                            ),
                            padding: EdgeInsets.symmetric(
                              horizontal: context.getResponsiveSize(5),
                            ),
                            decoration: BoxDecoration(
                              color: AppColors.danger,
                              borderRadius: BorderRadius.circular(14),
                            ),
                            alignment: Alignment.centerRight,
                            child: Icon(
                              Icons.delete_outline_rounded,
                              color: Colors.white,
                              size: context.getResponsiveSize(6),
                            ),
                          ),
                          child: GestureDetector(
                            onTap: () {
                              Get.toNamed(
                                AppRoutes.details,
                                arguments: item.product,
                              );
                            },
                            child: Container(
                              margin: EdgeInsets.only(
                                bottom: context.heightPercent(0.8),
                              ),
                              padding: EdgeInsets.all(
                                context.getResponsiveSize(2.5),
                              ),
                              decoration: BoxDecoration(
                                color: Colors.white,
                                borderRadius: BorderRadius.circular(14),
                                border: Border.all(
                                  color: AppColors.cardBorder,
                                ),
                              ),
                              child: Row(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  ClipRRect(
                                    borderRadius: BorderRadius.circular(12),
                                    child: Container(
                                      width: context.getResponsiveSize(20),
                                      height: context.getResponsiveSize(20),
                                      color: AppColors.warmShimmerHighlight,
                                      child: isValidImageUrl(imageURL)
                                          ? CachedNetworkImage(
                                              imageUrl: imageURL ?? '',
                                              fit: BoxFit.contain,
                                              placeholder: (context, url) {
                                                return Shimmer.fromColors(
                                                  baseColor:
                                                      AppColors.warmShimmerBase,
                                                   highlightColor:
                                                       AppColors.warmShimmerHighlight,
                                                  child: Container(
                                                      color: Colors.white),
                                                );
                                              },
                                              errorWidget:
                                                  (context, url, error) {
                                                return Center(
                                                  child: Icon(
                                                    Icons
                                                        .image_not_supported_outlined,
                                                    color:
                                                        Colors.grey.shade500,
                                                    size:
                                                        context.getResponsiveSize(
                                                            6),
                                                  ),
                                                );
                                              },
                                            )
                                          : Center(
                                              child: Icon(
                                                Icons.image_outlined,
                                                color:
                                                        AppColors.placeholderIcon,
                                                size:
                                                    context.getResponsiveSize(6),
                                              ),
                                            ),
                                    ),
                                  ),
                                  SizedBox(width: context.getResponsiveSize(2.5)),
                                  Expanded(
                                    child: Column(
                                      crossAxisAlignment:
                                          CrossAxisAlignment.start,
                                      children: [
                                        Text(
                                          item.product.name,
                                          maxLines: 2,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontSize:
                                                context.getResponsiveSize(3.8),
                                            fontWeight: FontWeight.w700,
                                            color: AppColors.textDark,
                                            height: 1.2,
                                          ),
                                        ),
                                        if (item.product.touch != null) ...[
                                          SizedBox(
                                              height:
                                                  context.heightPercent(0.2)),
                                          Text(
                                            item.product.touch!,
                                            style: TextStyle(
                                              fontSize:
                                                  context.getResponsiveSize(3.0),
                                              color: AppColors.textMuted,
                                            ),
                                          ),
                                        ],
                                        if (item.product.grossWeight !=
                                            null) ...[
                                          SizedBox(
                                              height:
                                                  context.heightPercent(0.2)),
                                          Text(
                                            'Gross Wt: ${item.product.grossWeight}g',
                                            style: TextStyle(
                                              fontSize:
                                                  context.getResponsiveSize(3.0),
                                              color: AppColors.textMuted,
                                            ),
                                          ),
                                        ],
                                        if (item.product.karigarNetWt !=
                                                null) ...[
                                          SizedBox(
                                              height:
                                                  context.heightPercent(0.2)),
                                          Text(
                                            'Net Wt: ${item.product.karigarNetWt}g',
                                            style: TextStyle(
                                              fontSize:
                                                  context.getResponsiveSize(3.0),
                                              color: AppColors.textMuted,
                                            ),
                                          ),
                                        ],
                                        if (item.product.size != null) ...[
                                          SizedBox(
                                              height:
                                                  context.heightPercent(0.2)),
                                          Text(
                                            item.product.size!,
                                            style: TextStyle(
                                              fontSize:
                                                  context.getResponsiveSize(3.0),
                                              color: AppColors.textMuted,
                                            ),
                                          ),
                                        ],
                                        if (_isRetailer && price != null) ...[
                                          SizedBox(
                                              height:
                                                  context.heightPercent(0.5)),
                                          Text(
                                            "₹${formatIndianPrice(price)}",
                                            style: TextStyle(
                                              fontSize:
                                                  context.getResponsiveSize(4.2),
                                              color: AppColors.primaryGold,
                                              fontWeight: FontWeight.w700,
                                            ),
                                          ),
                                        ],
                                      ],
                                    ),
                                  ),
                                  SizedBox(width: context.getResponsiveSize(2)),
                                  _quantityControls(
                                    context,
                                    quantity: item.quantity,
                                    onDecrement: () {
                                      cartController.decrementQuantity(
                                        item.product.id,
                                      );
                                    },
                                    onIncrement: () {
                                      cartController.incrementQuantity(
                                        item.product.id,
                                      );
                                    },
                                  ),
                                ],
                              ),
                            ),
                          ),
                        );
                      }),
                      SizedBox(height: context.heightPercent(0.5)),
                      if (hasGross ||
                          hasNet ||
                          _isRetailer)
                        _priceBreakdown(
                          context,
                          totalGrossWt: totalGrossWt,
                          totalNetWt: totalNetWt,
                          hasGross: hasGross,
                          hasNet: hasNet,
                        ),
                      SizedBox(height: context.heightPercent(2)),
                    ],
                  );
                }),
              ),
              Obx(() {
                if (cartController.items.isEmpty) {
                  return const SizedBox.shrink();
                }
                return _actionButtons(context);
              }),
            ],
          ),
        ),
      );
  }

  Widget _quantityControls(
    BuildContext context, {
    required int quantity,
    required VoidCallback onDecrement,
    required VoidCallback onIncrement,
  }) {
    return Container(
      width: context.getResponsiveSize(28),
      height: context.heightPercent(3.8),
      decoration: BoxDecoration(
        color: AppColors.warmBgLight,
        borderRadius: BorderRadius.circular(12),
      ),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceEvenly,
        children: [
          _quantityButton(
            context,
            icon: Icons.remove,
            onTap: onDecrement,
          ),
          Text(
            '$quantity',
            style: TextStyle(
              fontSize: context.getResponsiveSize(3.8),
              fontWeight: FontWeight.w700,
              color: AppColors.textDark,
            ),
          ),
          _quantityButton(
            context,
            icon: Icons.add,
            onTap: onIncrement,
          ),
        ],
      ),
    );
  }

  Widget _quantityButton(
    BuildContext context, {
    required IconData icon,
    required VoidCallback onTap,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Container(
        width: context.getResponsiveSize(6),
        height: context.getResponsiveSize(6),
        decoration: const BoxDecoration(
          color: Colors.white,
          shape: BoxShape.circle,
        ),
        child: Icon(
          icon,
          size: context.getResponsiveSize(3.2),
          color: AppColors.textDark,
        ),
      ),
    );
  }

  Widget _priceBreakdown(
    BuildContext context, {
    required double totalGrossWt,
    required double totalNetWt,
    required bool hasGross,
    required bool hasNet,
  }) {
    return Obx(() {
      final subtotal = cartController.subtotal;
      final gst = subtotal * 0.03;
      final total = subtotal + gst;

      return Container(
        width: double.infinity,
        padding: EdgeInsets.all(context.getResponsiveSize(5)),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(20),
          border: Border.all(color: AppColors.cardBorder),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_isRetailer) ...[
              Text(
                'Price Breakdown',
                style: TextStyle(
                  fontSize: context.getResponsiveSize(5.1),
                  fontWeight: FontWeight.w700,
                  color: AppColors.textDark,
                ),
              ),
              SizedBox(height: context.heightPercent(1)),
              Container(height: 1, color: AppColors.divider),
            ],
            if (hasGross)
              _breakdownRow(
                context,
                "Total Gross Wt",
                "${formatWeight(totalGrossWt)}g",
              ),
            if (hasNet)
              _breakdownRow(
                context,
                "Total Net Wt",
                "${formatWeight(totalNetWt)}g",
              ),
            if ((hasGross || hasNet) && _isRetailer)
              Padding(
                padding: EdgeInsets.symmetric(
                  vertical: context.heightPercent(1.5),
                ),
                child: Container(height: 1, color: AppColors.divider),
              ),
            if (_isRetailer) ...[
              _breakdownRow(
                context,
                "Gold Value",
                "₹${formatIndianPrice(subtotal)}",
              ),
              _breakdownRow(
                context,
                "GST (3%)",
                "₹${formatIndianPrice(gst)}",
              ),
              Padding(
                padding: EdgeInsets.symmetric(
                  vertical: context.heightPercent(1.5),
                ),
                child: Container(height: 1, color: AppColors.divider),
              ),
              _breakdownRow(
                context,
                "TOTAL",
                "₹${formatIndianPrice(total)}",
                bold: true,
              ),
            ],
          ],
        ),
      );
    });
  }

  Widget _actionButtons(BuildContext context) {
    return Obx(() {
      final hasItems = cartController.items.isNotEmpty;

      return Row(
        children: [
          Expanded(
            child: SizedBox(
              height: context.heightPercent(5),
              child: OutlinedButton(
                style: OutlinedButton.styleFrom(
                  side: BorderSide(color: AppColors.primaryGold),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: hasItems
                    ? () {
                        final products = cartController.items
                            .map((e) => e.product)
                            .toList();
                        final quantities = cartController.items
                            .map((e) => e.quantity)
                            .toList();
                        _sendPdfToWhatsApp(context, products, quantities);
                      }
                    : null,
                child: Text(
                  'Enquire',
                  style: TextStyle(
                    fontSize: context.getResponsiveSize(4),
                    color: hasItems
                        ? AppColors.primaryGold
                        : AppColors.primaryGold.withValues(alpha: 0.45),
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ),
          SizedBox(width: context.getResponsiveSize(3)),
          Expanded(
            child: SizedBox(
              height: context.heightPercent(5),
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  elevation: 0,
                  backgroundColor: AppColors.primaryGold,
                  disabledBackgroundColor:
                      AppColors.primaryGold.withValues(alpha: 0.45),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(14),
                  ),
                ),
                onPressed: hasItems
                    ? () {
                        Get.toNamed(AppRoutes.checkout);
                      }
                    : null,
                child: Text(
                  'Checkout',
                  style: TextStyle(
                    fontSize: context.getResponsiveSize(4),
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ),
        ],
      );
    });
  }

  Future<void> _sendPdfToWhatsApp(
    BuildContext context,
    List<ProductModel> products,
    List<int> quantities,
  ) async {
    final shareOrigin = ShareService.shareOriginOf(context);
    final packages = await ShareService.getAvailableWhatsAppPackages();
    if (packages.isEmpty) {
      if (mounted) ToastUtils.showError('WhatsApp is not installed');
      return;
    }

    String? selectedPackage;
    if (packages.length > 1) {
      selectedPackage = await WhatsAppUtil.showPackagePicker(context);
      if (selectedPackage == null) return;
    } else {
      selectedPackage = packages.first;
    }

    final progress = ValueNotifier<double>(0.0);
    final cancelled = ValueNotifier<bool>(false);

    PdfLoadingDialog.show(
      context,
      message: 'Preparing PDF...',
      progress: progress,
      onCancel: () {
        cancelled.value = true;
      },
    );

    final navigator = Navigator.of(context);
    bool dialogDismissed = false;
    try {
      final productNames = products.map((p) => p.name).join(', ');
      final message = 'Cart Enquiry\n\nProducts: $productNames\n\n'
          'Please find the attached PDF for details.';

      final phone = await AdminConstants.adminPhoneAsync;

      final result = await ShareService.shareCartEnquiryPdfToWhatsApp(
        products: products,
        quantities: quantities,
        message: message,
        phone: phone,
        packageName: selectedPackage,
        progress: progress,
        cancelled: cancelled,
        sharePositionOrigin: shareOrigin,
      );

      if (!cancelled.value) {
        navigator.pop();
        dialogDismissed = true;
      }

      if (!result.success && !cancelled.value && mounted) {
        if (result.filePath != null) {
          await ShareService.shareFiles(
            [XFile(result.filePath!, name: result.fileName)],
            text: message,
            sharePositionOrigin: shareOrigin,
          );
        } else {
          await WhatsAppUtil.launchWhatsApp(
            context,
            phone,
            message: message,
          );
        }
      }
    } catch (e) {
      if (!dialogDismissed && mounted) navigator.pop();
      if (mounted) ToastUtils.showError('Failed to prepare or share PDF');
    } finally {
      progress.dispose();
      cancelled.dispose();
    }
  }

  Widget _emptyCart(BuildContext context) {
    return Center(
      child: Padding(
        padding: EdgeInsets.symmetric(horizontal: context.getResponsiveSize(8)),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              width: context.getResponsiveSize(26),
              height: context.getResponsiveSize(26),
              decoration: BoxDecoration(
                color: AppColors.warmBgLighter,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.shopping_bag_outlined,
                size: context.getResponsiveSize(12),
                color: AppColors.primaryGold,
              ),
            ),
            SizedBox(height: context.heightPercent(2.2)),
            Text(
              "Your cart is empty",
              style: TextStyle(
                fontSize: context.getResponsiveSize(5.5),
                fontWeight: FontWeight.w700,
                color: AppColors.textDark,
              ),
            ),
            SizedBox(height: context.heightPercent(1)),
            Text(
              "Add items to your cart to continue to checkout.",
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: context.getResponsiveSize(3.8),
                color: AppColors.textMuted,
                height: 1.4,
              ),
            ),
            SizedBox(height: context.heightPercent(3)),
            SizedBox(
              width: double.infinity,
              height: context.heightPercent(6),
              child: ElevatedButton(
                style: ElevatedButton.styleFrom(
                  elevation: 0,
                  backgroundColor: AppColors.primaryGold,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(18),
                  ),
                ),
                onPressed: () {
                  if (Navigator.canPop(context)) {
                    Navigator.of(context)
                        .popUntil((route) => route.isFirst);
                  }
                  Get.find<NavigationController>()
                      .switchTab(NavigationController.searchIndex);
                },
                child: Text(
                  'Browse Products',
                  style: TextStyle(
                    fontSize: context.getResponsiveSize(4.5),
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _breakdownRow(
    BuildContext context,
    String left,
    String right, {
    bool bold = false,
  }) {
    return Padding(
      padding: EdgeInsets.symmetric(vertical: context.heightPercent(0.5)),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Flexible(
            child: Text(
              left,
            style: TextStyle(
              fontSize: context.getResponsiveSize(bold ? 4.2 : 3.9),
              color: bold ? AppColors.textDark : AppColors.textMuted,
              fontWeight: bold ? FontWeight.w700 : FontWeight.w500,
            ),
            overflow: TextOverflow.ellipsis,
          ),
        ),
        Text(
          right,
          style: TextStyle(
            fontSize: context.getResponsiveSize(bold ? 4.5 : 4.0),
              color: bold ? AppColors.primaryGold : AppColors.textDark,
              fontWeight: FontWeight.w700,
            ),
          ),
        ],
      ),
    );
  }
}
