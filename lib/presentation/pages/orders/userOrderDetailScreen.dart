import 'package:cached_network_image/cached_network_image.dart';
import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:ratnesh_gold_app/core/utils/formatters.dart';
import 'package:ratnesh_gold_app/core/services/share_service.dart';
import 'package:ratnesh_gold_app/core/theme/app_colors.dart';
import 'package:ratnesh_gold_app/core/widgets/pdf_loading_dialog.dart';
import 'package:ratnesh_gold_app/core/widgets/ratnesh_fallback.dart';
import 'package:ratnesh_gold_app/domain/entities/userOrderModel.dart';
import 'package:ratnesh_gold_app/utils/ContextExtensions.dart';
import 'package:ratnesh_gold_app/core/constants/admin_constants.dart';
import 'package:ratnesh_gold_app/utils/whatsapp_util.dart';
import 'package:share_plus/share_plus.dart';
import 'package:ratnesh_gold_app/presentation/controllers/AuthController.dart';
import 'package:ratnesh_gold_app/core/widgets/status_border_card.dart';
import 'package:ratnesh_gold_app/presentation/controllers/admin/GoldRateController.dart';
import 'package:ratnesh_gold_app/core/utils/image_zoom_dialog.dart';
import 'package:ratnesh_gold_app/utils/product_navigation_util.dart';
import 'package:ratnesh_gold_app/utils/ToastUtil.dart' show ToastUtils;
import 'package:ratnesh_gold_app/core/constants/karat_constants.dart';
import 'package:ratnesh_gold_app/data/repositories/product_repository.dart';
import 'package:ratnesh_gold_app/presentation/pages/product/product_details_page.dart';
import 'package:ratnesh_gold_app/presentation/pages/product/widgets/pdf_page_tick_viewer.dart';

class UserOrderDetailScreen extends StatefulWidget {
  const UserOrderDetailScreen({super.key, required this.order});

  final UserOrderModel order;

  @override
  State<UserOrderDetailScreen> createState() => _UserOrderDetailScreenState();
}

class _UserOrderDetailScreenState extends State<UserOrderDetailScreen> {

  bool _showDesignTick = true;

  @override
  Widget build(BuildContext context) {
    final order = widget.order;

    return Scaffold(
      backgroundColor: AppColors.pageBg,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: AppColors.pageBg,
        leading: IconButton(
          icon: const Icon(Icons.arrow_back_ios_new_rounded, size: 20),
          onPressed: () => Get.back(),
        ),
        title: Text(
          "Order Details",
          style: TextStyle(
            color: AppColors.textDark,
            fontWeight: FontWeight.w700,
            fontSize: context.getResponsiveSize(5),
          ),
        ),
      ),
      body: SingleChildScrollView(
        padding: EdgeInsets.all(context.getResponsiveSize(4)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _buildStatusBadge(context, order),
            SizedBox(height: context.heightPercent(2)),
            _buildOrderItems(context, order),
            SizedBox(height: context.heightPercent(2)),
            _buildTotalsCard(context, order),
            if (order.adminMessage != null &&
                order.adminMessage!.isNotEmpty) ...[
              SizedBox(height: context.heightPercent(2)),
              _buildAdminMessage(context, order),
            ],
            SizedBox(height: context.heightPercent(2)),
            _buildActionButtons(context, order),
            SizedBox(height: context.heightPercent(4)),
          ],
        ),
      ),
    );
  }

  Widget _buildStatusBadge(BuildContext context, UserOrderModel order) {
    final statusInfo = getStatusInfo(order.status);

    return Align(
      alignment: Alignment.centerLeft,
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: context.getResponsiveSize(3),
          vertical: context.heightPercent(0.5),
        ),
        decoration: BoxDecoration(
          color: statusInfo.bgColor,
          borderRadius: BorderRadius.circular(100),
        ),
        child: Text(
          statusInfo.label,
          style: TextStyle(
            color: statusInfo.color,
            fontWeight: FontWeight.w700,
            fontSize: context.getResponsiveSize(3),
          ),
        ),
      ),
    );
  }

  Widget _buildOrderItems(BuildContext context, UserOrderModel order) {
    if (order.isCustomOrder) {
      return _buildCustomOrderDetails(context, order);
    }
    return _buildStandardOrderItems(context, order);
  }

  Widget _buildStandardOrderItems(BuildContext context, UserOrderModel order) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(context.getResponsiveSize(4)),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE7DED2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            "Order Items",
            style: TextStyle(
              fontWeight: FontWeight.w700,
              fontSize: context.getResponsiveSize(4.4),
            ),
          ),
          SizedBox(height: context.heightPercent(1.5)),
          ...List.generate(order.items.length, (index) {
            final item = order.items[index];
            final imageUrl = item.product.imageUrl;

            return Padding(
              padding: EdgeInsets.only(bottom: context.heightPercent(1.2)),
              child: GestureDetector(
                onTap: () {
                  ProductNavigationUtil.navigateToProductDetails(
                    id: item.product.id,
                    name: item.product.name,
                    tagNo: item.product.tagNo,
                    karat: item.product.karat,
                    nameSlug: item.product.slug,
                    imageUrl: item.product.imageUrl,
                    isActive: item.product.isActive,
                    rawData: {
                      if (item.product.karigarNetWt != null)
                        'KarigarNetWt': item.product.karigarNetWt,
                      if (item.product.karigarFineWt != null)
                        'KarigarFineWt': item.product.karigarFineWt,
                      if (item.product.size1 != null)
                        'Size1': item.product.size1,
                    },
                  );
                },
                child: Container(
                padding: EdgeInsets.all(context.getResponsiveSize(3)),
                decoration: BoxDecoration(
                  color: item.isRejected
                      ? Colors.red.withValues(alpha: 0.05)
                      : const Color(0xFFF9FAFB),
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(
                    color: item.isRejected
                        ? Colors.red.withValues(alpha: 0.2)
                        : Colors.grey.withValues(alpha: 0.1),
                  ),
                ),
                child: Row(
                  children: [
                    GestureDetector(
                      onTap: imageUrl != null && imageUrl.isNotEmpty
                          ? () => showImageZoomDialog(context, imageUrl)
                          : null,
                      child: ClipRRect(
                        borderRadius: BorderRadius.circular(10),
                        child: SizedBox(
                          width: context.getResponsiveSize(14),
                          height: context.getResponsiveSize(14),
                          child: imageUrl != null && imageUrl.isNotEmpty
                              ? CachedNetworkImage(
                                  imageUrl: imageUrl,
                                  fit: BoxFit.cover,
                                  placeholder: (_, _) => const Center(
                                    child: CircularProgressIndicator(strokeWidth: 2),
                                  ),
                                  errorWidget: (_, _, _) =>
                                      const RatneshFallback.xs(),
                                )
                              : const RatneshFallback.xs(),
                        ),
                      ),
                    ),
                    SizedBox(width: context.getResponsiveSize(3)),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Row(
                            children: [
                              Expanded(
                                child: Text(
                                  _cleanText(item.product.name) ?? 'Untitled',
                                  style: TextStyle(
                                    fontWeight: FontWeight.w600,
                                    fontSize: context.getResponsiveSize(3.8),
                                  ),
                                ),
                              ),
                              if (item.isRejected)
                                Container(
                                  padding: EdgeInsets.symmetric(
                                    horizontal: context.getResponsiveSize(1.5),
                                    vertical: context.heightPercent(0.2),
                                  ),
                                  decoration: BoxDecoration(
                                    color: Colors.red.withValues(alpha: 0.1),
                                    borderRadius: BorderRadius.circular(100),
                                  ),
                                  child: Text(
                                    "REJECTED",
                                    style: TextStyle(
                                      color: Colors.red,
                                      fontWeight: FontWeight.w700,
                                      fontSize: context.getResponsiveSize(2.2),
                                    ),
                                  ),
                              ),
                            ],
                          ),
                          SizedBox(height: context.heightPercent(0.5)),
                          if (item.product.tagNo != null && item.product.tagNo!.isNotEmpty)
                            Padding(
                              padding: EdgeInsets.only(
                                bottom: context.heightPercent(0.3),
                              ),
                              child: Text(
                                'Tag: ${item.product.tagNo}',
                                style: TextStyle(
                                  fontSize: context.getResponsiveSize(3.0),
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ),
                          if (item.product.karigarNetWt != null)
                            Padding(
                              padding: EdgeInsets.only(
                                bottom: context.heightPercent(0.3),
                              ),
                              child: Text(
                                'Net Wt: ${item.product.karigarNetWt!.toStringAsFixed(2)}g',
                                style: TextStyle(
                                  fontSize: context.getResponsiveSize(3.0),
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ),
                          if (item.product.size1 != null)
                            Padding(
                              padding: EdgeInsets.only(
                                bottom: context.heightPercent(0.3),
                              ),
                              child: Text(
                                'Size: ${item.product.size1}',
                                style: TextStyle(
                                  fontSize: context.getResponsiveSize(3.0),
                                  color: AppColors.textMuted,
                                ),
                              ),
                            ),
                          Padding(
                            padding: EdgeInsets.only(
                              bottom: context.heightPercent(0.3),
                            ),
                            child: Text(
                              'Qty: ${item.quantity}',
                              style: TextStyle(
                                fontSize: context.getResponsiveSize(3.0),
                                color: AppColors.textMuted,
                              ),
                            ),
                          ),
                          if (Get.find<AuthController>().user?.isRetailer == true)
                            _priceRow(context, item),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              ),
            );
          }),
        ],
      ),
    );
  }

  Widget _buildCustomOrderDetails(BuildContext context, UserOrderModel order) {
    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(context.getResponsiveSize(4)),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE7DED2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.handyman_rounded,
                size: context.getResponsiveSize(5),
                color: AppColors.primaryGold,
              ),
              SizedBox(width: context.getResponsiveSize(2)),
              Text(
                "Custom Order Details",
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: context.getResponsiveSize(4.4),
                ),
              ),
            ],
          ),
          SizedBox(height: context.heightPercent(1.5)),

          if (order.itemName != null)
            _customDetailRow(context, "Item", order.itemName!),
          if (order.weight != null)
            _customDetailRow(context, "Weight", "${order.weight}g"),
          if (order.noOfPieces != null)
            _customDetailRow(context, "Pieces", order.noOfPieces!),
          if (order.size != null)
            _customDetailRow(context, "Size", order.size!),
          if (order.lengthBroadness != null)
            _customDetailRow(context, "Length/Broadness", order.lengthBroadness!),
          if (order.productDescription != null)
            _customDetailRow(context, "Description", order.productDescription!),
          _customDetailRow(context, "Purity", order.purity ?? '-'),
          _customDetailRow(context, "Style", order.style ?? '-'),
          _customDetailRow(context, "Marking", order.marking ?? '-'),

          if (order.talkedToStaffName != null)
            _customDetailRow(context, "Contact Person", order.talkedToStaffName!),
          if (order.deliveryDate != null)
            _customDetailRow(
              context,
              "Delivery Date",
              formatOrderDate(order.deliveryDate!.toLocal()),
            ),

          if (order.selectedDesign != null) ...[
            SizedBox(height: context.heightPercent(1.5)),
            _buildSelectedDesignSection(context, order),
          ],

          if (order.items.isNotEmpty) ...[
            SizedBox(height: context.heightPercent(1.5)),
            Text(
              "Catalog Items",
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: context.getResponsiveSize(3.8),
                color: AppColors.textDark,
              ),
            ),
            SizedBox(height: context.heightPercent(1)),
            ...order.items.map((item) {
              final hasImage =
                  item.product.imageUrl != null &&
                  item.product.imageUrl!.isNotEmpty;
              return Padding(
                padding: EdgeInsets.only(bottom: context.heightPercent(1)),
                child: GestureDetector(
                  onTap: () => _navigateToProduct(context, item.product),
                  child: Row(
                    children: [
                      GestureDetector(
                        onTap: hasImage
                            ? () => showImageZoomDialog(
                                context,
                                item.product.imageUrl!,
                              )
                            : null,
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: SizedBox(
                            width: context.getResponsiveSize(12),
                            height: context.getResponsiveSize(12),
                            child: hasImage
                                ? CachedNetworkImage(
                                    imageUrl: item.product.imageUrl!,
                                    fit: BoxFit.cover,
                                    placeholder: (_, _) =>
                                        const Center(
                                          child: CircularProgressIndicator(
                                            strokeWidth: 2,
                                          ),
                                        ),
                                    errorWidget: (_, _, _) =>
                                        const RatneshFallback.xs(),
                                  )
                                : const RatneshFallback.xs(),
                          ),
                        ),
                      ),
                      SizedBox(width: context.getResponsiveSize(3)),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(
                              item.product.name,
                              style: TextStyle(
                                fontSize: context.getResponsiveSize(3.6),
                                fontWeight: FontWeight.w600,
                                color: AppColors.textDark,
                              ),
                            ),
                            SizedBox(height: context.heightPercent(0.3)),
                            Wrap(
                              spacing: context.getResponsiveSize(2),
                              runSpacing: context.heightPercent(0.3),
                              children: [
                                if (item.product.tagNo != null &&
                                    item.product.tagNo!.isNotEmpty)
                                  _buildItemChip(
                                    context,
                                    label: item.product.tagNo!,
                                  ),
                                if (item.quantity > 0)
                                  _buildItemChip(
                                    context,
                                    label: 'x${item.quantity}',
                                  ),
                                if (item.price > 0)
                                  _buildItemChip(
                                    context,
                                    label:
                                        '₹${item.price.toStringAsFixed(2)}',
                                  ),
                              ],
                            ),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
              );
            }),
          ],

          if (order.referenceImages.isNotEmpty) ...[
            SizedBox(height: context.heightPercent(1.5)),
            Text(
              "Reference Images",
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: context.getResponsiveSize(3.8),
                color: AppColors.textDark,
              ),
            ),
            SizedBox(height: context.heightPercent(1)),
            SizedBox(
              height: context.getResponsiveSize(20),
              child: ListView.separated(
                scrollDirection: Axis.horizontal,
                itemCount: order.referenceImages.length,
                separatorBuilder: (_, _) => SizedBox(
                  width: context.getResponsiveSize(2),
                ),
                itemBuilder: (_, i) => GestureDetector(
                  onTap: () => showImageZoomDialog(context, order.referenceImages[i]),
                  child: ClipRRect(
                    borderRadius: BorderRadius.circular(12),
                    child: CachedNetworkImage(
                      imageUrl: order.referenceImages[i],
                      width: context.getResponsiveSize(20),
                      height: context.getResponsiveSize(20),
                      fit: BoxFit.cover,
                      placeholder: (_, _) => const RatneshFallback.xs(),
                      errorWidget: (_, _, _) => const RatneshFallback.xs(),
                    ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildSelectedDesignSection(BuildContext context, UserOrderModel order) {
    final design = order.selectedDesign!;

    final aspect = (design.width > 0 && design.height > 0)
        ? design.width / design.height
        : 0.707;

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            Expanded(
              child: Text(
                "Selected Catalog Design",
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontWeight: FontWeight.w600,
                  fontSize: context.getResponsiveSize(3.8),
                  color: AppColors.textDark,
                ),
              ),
            ),
          ],
        ),
        SizedBox(height: context.heightPercent(0.5)),
        Row(
          mainAxisAlignment: MainAxisAlignment.end,
          children: [
            Text(
              "Show tick-mark",
              style: TextStyle(
                fontSize: context.getResponsiveSize(3.5),
                fontWeight: FontWeight.w600,
                color: AppColors.textMuted,
              ),
            ),
            Transform.scale(
              scale: 0.85,
              child: Switch(
                value: _showDesignTick,
                activeThumbColor: AppColors.primaryGold,
                onChanged: (value) => setState(() => _showDesignTick = value),
              ),
            ),
          ],
        ),
        SizedBox(height: context.heightPercent(0.5)),
        Container(
          width: double.infinity,
          padding: EdgeInsets.all(context.getResponsiveSize(3)),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            border: Border.all(color: const Color(0xFFE7DED2)),
          ),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                "${design.catalogTitle} · Page ${design.pageNumber}",
                style: TextStyle(
                  fontSize: context.getResponsiveSize(3.4),
                  fontWeight: FontWeight.w600,
                  color: AppColors.textDark,
                ),
              ),
              SizedBox(height: context.heightPercent(1)),
              AspectRatio(
                aspectRatio: aspect,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(12),
                  child: ColoredBox(
                    color: Colors.black,
                    child: PdfPageTickViewer(
                      imageUrl: design.imageUrl,
                      imageWidth: design.width,
                      imageHeight: design.height,
                      initialTick: Offset(design.x, design.y),
                      interactive: false,
                      showTick: _showDesignTick,
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildItemChip(BuildContext context, {required String label}) {
    return Container(
      padding: EdgeInsets.symmetric(
        horizontal: context.getResponsiveSize(2),
        vertical: context.heightPercent(0.2),
      ),
      decoration: BoxDecoration(
        color: AppColors.pageBg,
        borderRadius: BorderRadius.circular(6),
      ),
      child: Text(
        label,
        style: TextStyle(
          fontSize: context.getResponsiveSize(2.8),
          fontWeight: FontWeight.w600,
          color: AppColors.textMuted,
        ),
      ),
    );
  }

  Future<void> _navigateToProduct(
    BuildContext context,
    UserOrderProductModel product,
  ) async {
    if (product.tagNo == null || product.tagNo!.isEmpty) {
      ProductNavigationUtil.navigateToProductDetails(
        id: product.id,
        name: product.name,
        tagNo: product.tagNo,
        karat: product.karat,
        nameSlug: product.slug,
        imageUrl: product.imageUrl,
        isActive: product.isActive,
        rawData: {
          if (product.karigarNetWt != null)
            'KarigarNetWt': product.karigarNetWt,
          if (product.karigarFineWt != null)
            'KarigarFineWt': product.karigarFineWt,
          if (product.size1 != null) 'Size1': product.size1,
        },
      );
      return;
    }

    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (_) => const Center(child: CircularProgressIndicator()),
    );

    try {
      final repo = ProductRepository();
      final fullProduct = await repo.fetchProductByTagNo(product.tagNo!);

      if (mounted) Navigator.of(context).pop();

      if (fullProduct != null && mounted) {
        Get.to(() => ProductDetailsPage(product: fullProduct));
      } else if (mounted) {
        ToastUtils.showError('Product not found');
      }
    } catch (e) {
      if (mounted) Navigator.of(context).pop();
      if (mounted) {
        ToastUtils.showError('Failed to load product');
      }
    }
  }

  Widget _customDetailRow(BuildContext context, String label, String value) {
    return Padding(
      padding: EdgeInsets.only(bottom: context.heightPercent(0.8)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SizedBox(
            width: context.getResponsiveSize(24),
            child: Text(
              label,
              style: TextStyle(
                fontWeight: FontWeight.w500,
                fontSize: context.getResponsiveSize(3.5),
                color: AppColors.textMuted,
              ),
            ),
          ),
          SizedBox(width: context.getResponsiveSize(2)),
          Expanded(
            child: Text(
              value,
              style: TextStyle(
                fontWeight: FontWeight.w600,
                fontSize: context.getResponsiveSize(3.5),
                color: AppColors.textDark,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _priceRow(BuildContext context, UserOrderItemModel item) {
    final goldRate = Get.find<GoldRateController>().currentRate;
    final netWt = item.product.karigarNetWt;
    if (goldRate == null || netWt == null) return const SizedBox.shrink();
    final price = GoldRateController.calculatePrice(
      fineWeight: netWt,
      ratePer10Gram: goldRate.rate,
    );
    if (price == null) return const SizedBox.shrink();
    return Padding(
      padding: EdgeInsets.only(bottom: context.heightPercent(0.3)),
      child: Text(
        'Price: \u20B9${formatIndianPrice(price)}',
        style: TextStyle(
          fontSize: context.getResponsiveSize(3.0),
          color: AppColors.primaryGold,
          fontWeight: FontWeight.w600,
        ),
      ),
    );
  }

  Widget _buildTotalsCard(BuildContext context, UserOrderModel order) {
    final isRetailer = Get.find<AuthController>().user?.isRetailer == true;
    final goldRate = Get.find<GoldRateController>().currentRate;

    final hasNet = order.items.any((i) => i.product.karigarNetWt != null);
    final totalNetWt = order.items.fold<double>(
      0,
      (sum, i) => sum + ((i.product.karigarNetWt ?? 0) * i.quantity),
    );

    double? totalPrice;
    if (isRetailer && goldRate != null) {
      totalPrice = order.items.fold<double>(
        0,
        (sum, i) {
          final price = GoldRateController.calculatePrice(
            fineWeight: i.product.karigarNetWt ?? 0,
            ratePer10Gram: goldRate.rate,
          );
          return sum + ((price ?? 0) * i.quantity);
        },
      );
    }

    if (!hasNet && totalPrice == null) return const SizedBox.shrink();

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(context.getResponsiveSize(4)),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE7DED2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: EdgeInsets.all(context.getResponsiveSize(2.5)),
                decoration: BoxDecoration(
                  color: AppColors.primaryGold.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Icon(
                  Icons.scale_rounded,
                  color: AppColors.primaryGold,
                  size: context.getResponsiveSize(5),
                ),
              ),
              SizedBox(width: context.getResponsiveSize(3)),
              Expanded(
                child: Text(
                  "Totals",
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: context.getResponsiveSize(4.4),
                    color: AppColors.textDark,
                  ),
                ),
              ),
            ],
          ),
          SizedBox(height: context.heightPercent(1.5)),
          if (hasNet)
            _totalsRow(
              context,
              label: "Total Weight",
              value: "${formatWeight(totalNetWt)}g",
            ),
          if (totalPrice != null) ...[
            if (hasNet) SizedBox(height: context.heightPercent(1)),
            _totalsRow(
              context,
              label: "Total Price",
              value: "₹${formatIndianPrice(totalPrice)}",
              emphasized: true,
            ),
          ],
        ],
      ),
    );
  }

  Widget _totalsRow(
    BuildContext context, {
    required String label,
    required String value,
    bool emphasized = false,
  }) {
    return Row(
      children: [
        Expanded(
          child: Text(
            label,
            style: TextStyle(
              fontWeight: FontWeight.w600,
              fontSize: context.getResponsiveSize(4),
              color: AppColors.textMuted,
            ),
          ),
        ),
        Text(
          value,
          style: TextStyle(
            fontWeight: emphasized ? FontWeight.w800 : FontWeight.w600,
            fontSize: context.getResponsiveSize(4),
            color: emphasized ? AppColors.primaryGold : AppColors.textDark,
          ),
        ),
      ],
    );
  }

  Widget _buildAdminMessage(BuildContext context, UserOrderModel order) {
    final isRejected = order.status.toLowerCase() == 'rejected';

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(context.getResponsiveSize(4)),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(20),
        border: Border.all(color: const Color(0xFFE7DED2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(
                Icons.info_outline_rounded,
                color: isRejected ? Colors.red : AppColors.primaryGold,
                size: context.getResponsiveSize(4.5),
              ),
              SizedBox(width: context.getResponsiveSize(2)),
              Text(
                isRejected ? "Rejection Reason" : "Message",
                style: TextStyle(
                  fontWeight: FontWeight.w700,
                  fontSize: context.getResponsiveSize(4.4),
                ),
              ),
            ],
          ),
          SizedBox(height: context.heightPercent(1)),
          Container(
            width: double.infinity,
            padding: EdgeInsets.all(context.getResponsiveSize(3)),
            decoration: BoxDecoration(
              color: isRejected
                  ? Colors.red.withValues(alpha: 0.05)
                  : AppColors.primaryGold.withValues(alpha: 0.05),
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: isRejected
                    ? Colors.red.withValues(alpha: 0.15)
                    : AppColors.primaryGold.withValues(alpha: 0.15),
              ),
            ),
            child: Text(
              order.adminMessage!,
              style: TextStyle(
                fontSize: context.getResponsiveSize(3.4),
                color: AppColors.textDark,
                height: 1.5,
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildActionButtons(BuildContext context, UserOrderModel order) {
    return SizedBox(
      width: double.infinity,
      height: context.heightPercent(5),
      child: OutlinedButton(
        style: OutlinedButton.styleFrom(
          side: BorderSide(color: AppColors.primaryGold),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
          ),
        ),
        onPressed: () => _openWhatsAppWithPdf(context, order),
        child: Text(
          'Enquire',
          style: TextStyle(
            fontSize: context.getResponsiveSize(4),
            color: AppColors.primaryGold,
            fontWeight: FontWeight.w600,
          ),
        ),
      ),
    );
  }

  Future<void> _openWhatsAppWithPdf(BuildContext context, UserOrderModel order) async {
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

    final displayId = order.orderToken != null
        ? '#${order.orderToken}'
        : '#${order.id.substring(0, 8).toUpperCase()}';
    final message = 'Hello, I need help with my order $displayId';

    _shareWithLoading(
      context,
      (progress, cancelled) async {
        final items = order.items.map((item) {
          final name = item.product.name;
          String? karat;

          if (item.product.karat != null && item.product.karat!.isNotEmpty) {
            final n = KaratConstants.karatNumber(item.product.karat!);
            if (n != null) {
              final purity = KaratConstants.touchValueFor('${n}K');
              karat = purity > 0 ? '${n}K ($purity)' : '${n}K';
            }
          }

          if (karat == null && item.product.tagNo != null && item.product.tagNo!.length >= 2) {
            final prefix = item.product.tagNo!.substring(0, 2);
            final n = int.tryParse(prefix);
            if (n != null) {
              final touch = n < 100 ? n * 10 : n;
              final karatNum = KaratConstants.karatFromTouchValue(touch);
              if (karatNum != null) {
                final purity = KaratConstants.touchValueFor('${karatNum}K');
                karat = purity > 0 ? '${karatNum}K ($purity)' : '${karatNum}K';
              }
            }
          }

          if (karat == null) {
            final match = RegExp(r'(\d+)\s*K', caseSensitive: false).firstMatch(name);
            if (match != null) {
              final n = int.tryParse(match.group(1)!);
              if (n != null && [9, 14, 18, 20, 22, 24].contains(n)) {
                final purity = KaratConstants.touchValueFor('${n}K');
                karat = purity > 0 ? '${n}K ($purity)' : '${n}K';
              }
            }
          }
          return {
            'name': name,
            'imageUrl': item.product.displayImageUrl,
            'quantity': item.quantity,
            'price': item.price,
            'isRejected': item.isRejected,
            'netWeight': item.product.karigarNetWt,
            'karat': karat,
          };
        }).toList();

        final phone = await AdminConstants.adminPhoneAsync;

        final result = await ShareService.shareOrderPdfToWhatsApp(
          orderId: order.id,
          orderToken: order.orderToken,
          status: order.status,
          createdAt: order.createdAt,
          updatedAt: order.updatedAt,
          items: items,
          totalAmount: order.totalAmount,
          message: message,
          phone: phone,
          packageName: selectedPackage,
          progress: progress,
          cancelled: cancelled,
          sharePositionOrigin: shareOrigin,
        );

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
      },
      'Preparing PDF...',
    );
  }



  void _shareWithLoading(
    BuildContext context,
    Future<void> Function(ValueNotifier<double> progress, ValueNotifier<bool> cancelled) shareFn,
    String message, {
    VoidCallback? onComplete,
  }) {
    final progress = ValueNotifier<double>(0.0);
    final cancelled = ValueNotifier<bool>(false);

    PdfLoadingDialog.show(
      context,
      message: message,
      progress: progress,
      onCancel: () {
        cancelled.value = true;
      },
    );

    shareFn(progress, cancelled).whenComplete(() {
      progress.dispose();
      cancelled.dispose();
      if (mounted && !cancelled.value) {
        Navigator.of(context).pop();
        onComplete?.call();
      }
    });
  }



  static String? _cleanText(String? value) {
    final cleaned = value?.trim();
    if (cleaned == null ||
        cleaned.isEmpty ||
        cleaned.toLowerCase() == 'null') {
      return null;
    }
    return cleaned;
  }

}



