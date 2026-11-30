import 'package:flutter/material.dart';
import 'package:get/get.dart';
import 'package:ratnesh_gold_app/core/theme/app_colors.dart';
import 'package:ratnesh_gold_app/core/widgets/nav_bar_spacer.dart';
import 'package:ratnesh_gold_app/app/routes/app_routes.dart';
import 'package:ratnesh_gold_app/presentation/controllers/AuthController.dart';
import 'package:ratnesh_gold_app/presentation/controllers/userOrderController.dart';
import 'package:ratnesh_gold_app/presentation/pages/admin/adminPanelScreen.dart';
import 'package:ratnesh_gold_app/presentation/pages/admin/superAdminPanelScreen.dart';
import 'package:ratnesh_gold_app/presentation/pages/ancillary/ancillary_page_screen.dart';
import 'package:ratnesh_gold_app/presentation/pages/orders/my_orders_page.dart';
import 'package:ratnesh_gold_app/presentation/pages/share/share_page.dart';
import 'package:ratnesh_gold_app/presentation/pages/wishlist/wishlist_page.dart';
import 'package:ratnesh_gold_app/presentation/controllers/wishlist_controller.dart';
import 'package:ratnesh_gold_app/utils/ContextExtensions.dart';
import 'package:ratnesh_gold_app/utils/Enums.dart';
import 'package:intl/intl.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});

  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  late final UserOrderController orderController;
  late final AuthController authController;
  late final WishlistController wishlistController;

  final GlobalKey<ScaffoldState> scaffoldKey = GlobalKey<ScaffoldState>();
  Worker? _adminWorker;

  @override
  void initState() {
    super.initState();

    orderController = Get.isRegistered<UserOrderController>()
        ? Get.find<UserOrderController>()
        : Get.put(UserOrderController(), permanent: true);

    if (Get.isRegistered<AuthController>()) {
      authController = Get.find<AuthController>();
    } else {
      authController = Get.put(AuthController());
    }

    if (Get.isRegistered<WishlistController>()) {
      wishlistController = Get.find<WishlistController>();
    } else {
      wishlistController = Get.put(WishlistController());
    }

    _adminWorker = ever(authController.isAdminRx, (_) {
      if (mounted) setState(() {});
    });

    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!authController.isAdmin) {
        orderController.fetchUserOrders();
        authController.syncProfile();
      }
    });
  }

  @override
  void dispose() {
    _adminWorker?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isAdmin = authController.isAdmin;

    return Scaffold(
      backgroundColor: AppColors.pageBg,
      key: scaffoldKey,
      appBar: AppBar(
        elevation: 0,
        backgroundColor: AppColors.pageBg,
        toolbarHeight: MediaQuery.of(context).size.width >= 600
            ? context.heightPercent(8)
            : null,
        automaticallyImplyLeading: false,
        leading: const SizedBox.shrink(),
        leadingWidth: 0,
        centerTitle: false, 
        titleSpacing: context.getResponsiveSize(4),
        title: Text(
          isAdmin
              ? (authController.user?.role == 'SUPERADMIN'
                  ? "Super Admin Panel"
                  : "Admin Panel")
              : "Profile",
          style: TextStyle(
            color: AppColors.textDark,
            fontWeight: FontWeight.w700,
            fontSize: context.getResponsiveSize(5.5),
          ),
        ),
        actions: [
          Padding(
            padding: EdgeInsets.only(right: context.getResponsiveSize(2)),
            child: GestureDetector(
              onTap: () {
                showDialog(
                  context: context,
                  builder: (_) => AlertDialog(
                    backgroundColor: context.colorPalette.backgroundColor,
                    shape: RoundedRectangleBorder(
                      borderRadius: BorderRadius.circular(16),
                    ),
                    title: Row(
                      children: [
                        Container(
                          padding: const EdgeInsets.all(6),
                          decoration: BoxDecoration(
                            color: Colors.red.withValues(alpha: 0.1),
                            borderRadius: BorderRadius.circular(8),
                          ),
                          child: const Icon(
                            Icons.logout_rounded,
                            color: Colors.red,
                            size: 20,
                          ),
                        ),
                        SizedBox(width: context.getResponsiveSize(2)),
                        Text(
                          'Logout',
                          style: TextStyle(
                            fontSize: context.getResponsiveSize(4.5),
                            fontWeight: FontWeight.w700,
                            color: context.colorPalette.textColor,
                          ),
                        ),
                      ],
                    ),
                    content: Text(
                      'Are you sure you want to logout?',
                      style: TextStyle(
                        fontSize: context.getResponsiveSize(3.8),
                        color: context.colorPalette.subTitleColor,
                      ),
                    ),
                    actions: [
                      TextButton(
                        onPressed: () => Get.back(),
                        child: Text(
                          'Cancel',
                          style: TextStyle(
                            color: context.colorPalette.subTitleColor,
                          ),
                        ),
                      ),
                      ElevatedButton(
                        onPressed: () async {
                          Get.back();
                          if (isAdmin) {
                            await authController.logoutAdmin(context);
                          } else {
                            await authController.logoutUser(context);
                          }
                          Get.offAllNamed(AppRoutes.login);
                        },
                        style: ElevatedButton.styleFrom(
                          backgroundColor: Colors.red,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(10),
                          ),
                        ),
                        child: const Text(
                          'Logout',
                          style: TextStyle(
                            color: Colors.white,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ],
                  ),
                );
              },
              child: Container(
                padding: EdgeInsets.all(context.getResponsiveSize(2.5)),
                decoration: BoxDecoration(
                  color: Colors.white,
                  borderRadius: BorderRadius.circular(14),
                  boxShadow: [
                    BoxShadow(
                      color: Colors.black.withValues(alpha: 0.05),
                      blurRadius: 8,
                      offset: const Offset(0, 3),
                    ),
                  ],
                ),
                child: Icon(
                  Icons.logout_rounded,
                  color: Colors.redAccent,
                  size: context.getResponsiveSize(6),
                ),
              ),
            ),
          ),
        ],
      ),

      body: isAdmin
          ? (authController.user?.role == 'SUPERADMIN'
              ? const SuperAdminPanelScreen()
              : const AdminPanelScreen())
          : Obx(() {
              if (orderController.ordersState == CurrentAppState.LOADING &&
                  orderController.userOrders.isEmpty) {
                return const Center(child: CircularProgressIndicator());
              }

              if (orderController.ordersState == CurrentAppState.ERROR &&
                  orderController.userOrders.isEmpty) {
                return Center(
                  child: Text(
                    "Failed to load orders",
                    style: TextStyle(
                      color: AppColors.textDark,
                      fontSize: context.getResponsiveSize(4),
                    ),
                  ),
                );
              }

              return SingleChildScrollView(
                padding: EdgeInsets.symmetric(
                  horizontal: context.getResponsiveSize(4),
                  vertical: context.heightPercent(1),
                ),

                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Container(
                      width: double.infinity,

                      padding: EdgeInsets.all(context.getResponsiveSize(5)),

                      decoration: BoxDecoration(
                        borderRadius: BorderRadius.circular(28),

                        gradient: const LinearGradient(
                          colors: [Color(0xFF1E1E1E), Color(0xFF2E2E2E)],
                          begin: Alignment.topLeft,
                          end: Alignment.bottomRight,
                        ),

                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.08),
                            blurRadius: 20,
                            offset: const Offset(0, 8),
                          ),
                        ],
                      ),

                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,

                        children: [
                          Row(
                            children: [
                              Container(
                                width: context.getResponsiveSize(18),

                                height: context.getResponsiveSize(18),

                                decoration: BoxDecoration(
                                  shape: BoxShape.circle,
                                  color: Colors.white.withValues(alpha: 0.15),
                                ),

                                child: Icon(
                                  Icons.person_rounded,
                                  color: Colors.white,
                                  size: context.getResponsiveSize(10),
                                ),
                              ),

                              SizedBox(width: context.getResponsiveSize(4)),

                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,

                                  children: [
                                    Text(
                                      authController.user?.name ?? "User",
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontWeight: FontWeight.w700,
                                        fontSize: context.getResponsiveSize(5.3),
                                      ),
                                    ),

                                    SizedBox(
                                      height: context.heightPercent(0.5),
                                    ),

                                    Text(
                                      "Premium Jewellery Customer",
                                      style: TextStyle(
                                        color: Colors.white.withValues(alpha: 0.7),
                                        fontSize: context.getResponsiveSize(3.5),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),

                          SizedBox(height: context.heightPercent(2)),

                          Container(
                            width: double.infinity,
                            padding: EdgeInsets.symmetric(
                              horizontal: context.getResponsiveSize(4),
                              vertical: context.heightPercent(1.2),
                            ),

                            decoration: BoxDecoration(
                              color: Colors.white.withValues(alpha: 0.08),

                              borderRadius: BorderRadius.circular(16),
                            ),

                            child: Row(
                              children: [
                                Icon(
                                  Icons.workspace_premium,
                                  color: Colors.amber,
                                  size: context.getResponsiveSize(5),
                                ),

                                SizedBox(width: context.getResponsiveSize(2)),

                                Expanded(
                                  child: Text(
                                    "Trusted Jewellery Buyer",
                                    style: TextStyle(
                                      color: Colors.white,
                                      fontSize: context.getResponsiveSize(3.7),
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),

                          if (authController.user?.isRetailer == true) ...[
                            SizedBox(height: context.heightPercent(1)),
                            Container(
                              width: double.infinity,
                              padding: EdgeInsets.symmetric(
                                horizontal: context.getResponsiveSize(4),
                                vertical: context.heightPercent(1.2),
                              ),
                              decoration: BoxDecoration(
                                color: const Color(0xFFD4AF37).withValues(alpha: 0.15),
                                borderRadius: BorderRadius.circular(16),
                              ),
                              child: Row(
                                children: [
                                  Icon(
                                    Icons.store_rounded,
                                    color: const Color(0xFFD4AF37),
                                    size: context.getResponsiveSize(5),
                                  ),
                                  SizedBox(width: context.getResponsiveSize(2)),
                                  Expanded(
                                    child: Text(
                                      "Retailer",
                                      style: TextStyle(
                                        color: Colors.white,
                                        fontSize: context.getResponsiveSize(3.7),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                          ],
                        ],
                      ),
                    ),

                    SizedBox(height: context.heightPercent(2)),

                    Divider(color: Colors.grey.shade300),

                    SizedBox(height: context.heightPercent(2)),

                    _wishlistLink(context),

                    SizedBox(height: context.heightPercent(1)),

                    GestureDetector(
                      onTap: () => Get.to(() => const MyOrdersPage()),
                      child: Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: context.getResponsiveSize(4),
                          vertical: context.heightPercent(1.5),
                        ),
                        decoration: BoxDecoration(
                          color: Colors.white,
                          borderRadius: BorderRadius.circular(14),
                          boxShadow: [
                            BoxShadow(
                              color: Colors.black.withValues(alpha: 0.03),
                              blurRadius: 8,
                              offset: const Offset(0, 3),
                            ),
                          ],
                        ),
                        child: Row(
                          children: [
                            Container(
                              padding: const EdgeInsets.all(8),
                              decoration: BoxDecoration(
                                color: AppColors.primaryGold.withValues(alpha: 0.1),
                                borderRadius: BorderRadius.circular(10),
                              ),
                              child: Icon(
                                Icons.receipt_long_rounded,
                                color: AppColors.primaryGold,
                                size: context.getResponsiveSize(5),
                              ),
                            ),
                            SizedBox(width: context.getResponsiveSize(3)),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    'My Orders',
                                    style: TextStyle(
                                      fontWeight: FontWeight.w600,
                                      fontSize: context.getResponsiveSize(4),
                                      color: AppColors.textDark,
                                    ),
                                  ),
                                  SizedBox(height: context.heightPercent(0.3)),
                                  Obx(
                                    () => Text(
                                      '${orderController.totalOrders} order${orderController.totalOrders != 1 ? 's' : ''}',
                                      style: TextStyle(
                                        color: AppColors.textMuted,
                                        fontSize: context.getResponsiveSize(3),
                                      ),
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            Icon(
                              Icons.chevron_right_rounded,
                              color: AppColors.textMuted,
                              size: context.getResponsiveSize(5),
                            ),
                          ],
                        ),
                      ),
                    ),

                    SizedBox(height: context.heightPercent(2)),

                    if (authController.user?.shareAccess == true) ...[
                      _shareCatalogLink(context),
                      SizedBox(height: context.heightPercent(2)),
                    ],

                    Divider(color: Colors.grey.shade300),

                    SizedBox(height: context.heightPercent(2)),

                    _buildUserDetailsCard(context),

                    SizedBox(height: context.heightPercent(2)),

                    Divider(color: Colors.grey.shade300),

                    SizedBox(height: context.heightPercent(2)),

                    Text(
                      "Security",
                      style: TextStyle(
                        fontSize: context.getResponsiveSize(6),
                        fontWeight: FontWeight.w700,
                        color: AppColors.textDark,
                      ),
                    ),

                    SizedBox(height: context.heightPercent(2)),

                    _changePasswordLink(context),

                    SizedBox(height: context.heightPercent(1)),

                    _deleteAccountLink(context),

                    SizedBox(height: context.heightPercent(2)),

                    Divider(color: Colors.grey.shade300),

                    SizedBox(height: context.heightPercent(2)),

                    Text(
                      "Help & Info",
                      style: TextStyle(
                        fontSize: context.getResponsiveSize(6),
                        fontWeight: FontWeight.w700,
                        color: AppColors.textDark,
                      ),
                    ),

                    SizedBox(height: context.heightPercent(2)),

                    _ancillaryLink(
                      context,
                      icon: Icons.description_rounded,
                      label: "Terms & Conditions",
                      pageKey: "TERMS",
                    ),
                    _ancillaryLink(
                      context,
                      icon: Icons.privacy_tip_rounded,
                      label: "Privacy Policy",
                      pageKey: "PRIVACY",
                    ),
                    _ancillaryLink(
                      context,
                      icon: Icons.info_outline_rounded,
                      label: "About Us",
                      pageKey: "ABOUT",
                    ),
                    _ancillaryLink(
                      context,
                      icon: Icons.replay_rounded,
                      label: "Refund Policy",
                      pageKey: "REFUND",
                    ),
                    _ancillaryLink(
                      context,
                      icon: Icons.location_city_rounded,
                      label: "City Policy",
                      pageKey: "CITY_POLICY",
                    ),
                    _ancillaryLink(
                      context,
                      icon: Icons.contact_mail_rounded,
                      label: "Contact Us",
                      pageKey: "CONTACT",
                    ),

                    const NavBarSpacer(),

                  ],
                ),
              );
            }),
    );
  }

  Widget _wishlistLink(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: context.heightPercent(1)),
      child: GestureDetector(
        onTap: () => Get.to(() => const WishlistPage()),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: context.getResponsiveSize(4),
            vertical: context.heightPercent(1.5),
          ),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: Colors.redAccent.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.favorite_rounded,
                  color: Colors.redAccent,
                  size: context.getResponsiveSize(5),
                ),
              ),
              SizedBox(width: context.getResponsiveSize(3)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Wishlist',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: context.getResponsiveSize(4),
                        color: AppColors.textDark,
                      ),
                    ),
                    SizedBox(height: context.heightPercent(0.3)),
                    Obx(
                      () => Text(
                        '${wishlistController.totalItems} item${wishlistController.totalItems != 1 ? 's' : ''}',
                        style: TextStyle(
                          color: AppColors.textMuted,
                          fontSize: context.getResponsiveSize(3),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textMuted,
                size: context.getResponsiveSize(5),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _shareCatalogLink(BuildContext context) {
    return GestureDetector(
      onTap: () => Get.to(() => const SharePage()),
      child: Container(
        padding: EdgeInsets.symmetric(
          horizontal: context.getResponsiveSize(4),
          vertical: context.heightPercent(1.5),
        ),
        decoration: BoxDecoration(
          color: Colors.white,
          borderRadius: BorderRadius.circular(14),
          boxShadow: [
            BoxShadow(
              color: Colors.black.withValues(alpha: 0.03),
              blurRadius: 8,
              offset: const Offset(0, 3),
            ),
          ],
        ),
        child: Row(
          children: [
            Container(
              padding: const EdgeInsets.all(8),
              decoration: BoxDecoration(
                color: AppColors.primaryGold.withValues(alpha: 0.1),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(
                Icons.ios_share_rounded,
                color: AppColors.primaryGold,
                size: context.getResponsiveSize(5),
              ),
            ),
            SizedBox(width: context.getResponsiveSize(3)),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Share Catalog',
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      fontSize: context.getResponsiveSize(4),
                      color: AppColors.textDark,
                    ),
                  ),
                  SizedBox(height: context.heightPercent(0.3)),
                  Text(
                    'Create and share catalog PDFs',
                    style: TextStyle(
                      color: AppColors.textMuted,
                      fontSize: context.getResponsiveSize(3),
                    ),
                  ),
                ],
              ),
            ),
            Icon(
              Icons.chevron_right_rounded,
              color: AppColors.textMuted,
              size: context.getResponsiveSize(5),
            ),
          ],
        ),
      ),
    );
  }

  Widget _changePasswordLink(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: context.heightPercent(1)),
      child: GestureDetector(
        onTap: () => Get.toNamed(AppRoutes.changePassword),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: context.getResponsiveSize(4),
            vertical: context.heightPercent(1.5),
          ),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.primaryGold.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.lock_outline_rounded,
                  color: AppColors.primaryGold,
                  size: context.getResponsiveSize(5),
                ),
              ),
              SizedBox(width: context.getResponsiveSize(3)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Change Password',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: context.getResponsiveSize(4),
                        color: AppColors.textDark,
                      ),
                    ),
                    SizedBox(height: context.heightPercent(0.3)),
                    Text(
                      'Keep your account secure',
                      style: TextStyle(
                        color: AppColors.textMuted,
                        fontSize: context.getResponsiveSize(3),
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textMuted,
                size: context.getResponsiveSize(5),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _deleteAccountLink(BuildContext context) {
    return Padding(
      padding: EdgeInsets.only(bottom: context.heightPercent(1)),
      child: GestureDetector(
        onTap: () => Get.toNamed(AppRoutes.deleteAccount),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: context.getResponsiveSize(4),
            vertical: context.heightPercent(1.5),
          ),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            children: [
              Container(
                padding: const EdgeInsets.all(8),
                decoration: BoxDecoration(
                  color: AppColors.dangerSoft,
                  borderRadius: BorderRadius.circular(10),
                ),
                child: Icon(
                  Icons.delete_forever_rounded,
                  color: AppColors.danger,
                  size: context.getResponsiveSize(5),
                ),
              ),
              SizedBox(width: context.getResponsiveSize(3)),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      'Delete Account',
                      style: TextStyle(
                        fontWeight: FontWeight.w600,
                        fontSize: context.getResponsiveSize(4),
                        color: AppColors.danger,
                      ),
                    ),
                    SizedBox(height: context.heightPercent(0.3)),
                    Text(
                      'Permanently remove your account',
                      style: TextStyle(
                        color: AppColors.textMuted,
                        fontSize: context.getResponsiveSize(3),
                      ),
                    ),
                  ],
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textMuted,
                size: context.getResponsiveSize(5),
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildUserDetailsCard(BuildContext context) {
    final user = authController.user;
    if (user == null) return const SizedBox.shrink();

    final details = <_DetailItem>[];

    details.add(_DetailItem(
      icon: Icons.email_rounded,
      label: 'Email',
      value: user.email,
    ));

    details.add(_DetailItem(
      icon: Icons.phone_rounded,
      label: 'Phone',
      value: user.phoneNumber,
    ));

    if (user.companyName != null && user.companyName!.isNotEmpty) {
      details.add(_DetailItem(
        icon: Icons.business_rounded,
        label: 'Company',
        value: user.companyName!,
      ));
    }

    if (user.gstNumber != null && user.gstNumber!.isNotEmpty) {
      details.add(_DetailItem(
        icon: Icons.receipt_rounded,
        label: 'GST Number',
        value: user.gstNumber!,
      ));
    }

    final locationParts = <String>[];
    if (user.area != null && user.area!.isNotEmpty) locationParts.add(user.area!);
    if (user.city != null && user.city!.isNotEmpty) locationParts.add(user.city!);
    if (user.state != null && user.state!.isNotEmpty) locationParts.add(user.state!);
    if (user.pincode != null && user.pincode!.isNotEmpty) locationParts.add(user.pincode!);
    if (locationParts.isNotEmpty) {
      details.add(_DetailItem(
        icon: Icons.location_on_rounded,
        label: 'Location',
        value: locationParts.join(', '),
      ));
    }

    if (user.createdAt.isNotEmpty) {
      try {
        final parsed = DateTime.parse(user.createdAt);
        final formatted = DateFormat('MMM yyyy').format(parsed);
        details.add(_DetailItem(
          icon: Icons.calendar_today_rounded,
          label: 'Member Since',
          value: formatted,
        ));
      } catch (_) {}
    }

    if (details.isEmpty) return const SizedBox.shrink();

    return Container(
      width: double.infinity,
      padding: EdgeInsets.all(context.getResponsiveSize(4)),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(18),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 8,
            offset: const Offset(0, 3),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Container(
                padding: const EdgeInsets.all(6),
                decoration: BoxDecoration(
                  color: AppColors.primaryGold.withValues(alpha: 0.1),
                  borderRadius: BorderRadius.circular(8),
                ),
                child: Icon(
                  Icons.person_rounded,
                  color: AppColors.primaryGold,
                  size: context.getResponsiveSize(4.5),
                ),
              ),
              SizedBox(width: context.getResponsiveSize(2)),
              Expanded(
                child: Text(
                  'Personal Details',
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontWeight: FontWeight.w700,
                    fontSize: context.getResponsiveSize(4.5),
                    color: AppColors.textDark,
                  ),
                ),
              ),
              GestureDetector(
                onTap: () => Get.toNamed(AppRoutes.editProfile),
                child: Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: context.getResponsiveSize(2.5),
                    vertical: context.heightPercent(0.6),
                  ),
                  decoration: BoxDecoration(
                    color: AppColors.primaryGold.withValues(alpha: 0.1),
                    borderRadius: BorderRadius.circular(100),
                  ),
                  child: Row(
                    mainAxisSize: MainAxisSize.min,
                    children: [
                      Icon(
                        Icons.edit_outlined,
                        color: AppColors.primaryGold,
                        size: context.getResponsiveSize(3.2),
                      ),
                      SizedBox(width: context.getResponsiveSize(1)),
                      Text(
                        'Edit',
                        style: TextStyle(
                          color: AppColors.primaryGold,
                          fontWeight: FontWeight.w700,
                          fontSize: context.getResponsiveSize(2.4),
                        ),
                      ),
                    ],
                  ),
                ),
              ),
              if (user.accountStatus != null) ...[
                SizedBox(width: context.getResponsiveSize(2)),
                Container(
                  padding: EdgeInsets.symmetric(
                    horizontal: context.getResponsiveSize(2),
                    vertical: context.heightPercent(0.3),
                  ),
                  decoration: BoxDecoration(
                    color: user.accountStatus!.toLowerCase() == 'active' || user.accountStatus!.toLowerCase() == 'approved'
                        ? const Color(0xFFE6F7EE)
                        : const Color(0xFFFFF4E5),
                    borderRadius: BorderRadius.circular(100),
                  ),
                  child: Text(
                    user.accountStatus![0].toUpperCase() + user.accountStatus!.substring(1),
                    style: TextStyle(
                      color: user.accountStatus!.toLowerCase() == 'active' || user.accountStatus!.toLowerCase() == 'approved'
                          ? const Color(0xFF2D8C56)
                          : Colors.orange,
                      fontWeight: FontWeight.w700,
                      fontSize: context.getResponsiveSize(2.2),
                    ),
                  ),
                ),
              ],
            ],
          ),
          SizedBox(height: context.heightPercent(2)),
          ...details.map((detail) => Padding(
                padding: EdgeInsets.only(bottom: context.heightPercent(1.2)),
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Icon(
                      detail.icon,
                      color: AppColors.textMuted,
                      size: context.getResponsiveSize(4),
                    ),
                    SizedBox(width: context.getResponsiveSize(2)),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            detail.label,
                            style: TextStyle(
                              color: AppColors.textMuted,
                              fontSize: context.getResponsiveSize(2.8),
                            ),
                          ),
                          SizedBox(height: context.heightPercent(0.2)),
                          Text(
                            detail.value,
                            style: TextStyle(
                              color: AppColors.textDark,
                              fontWeight: FontWeight.w600,
                              fontSize: context.getResponsiveSize(3.5),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              )),
        ],
      ),
    );
  }

  Widget _ancillaryLink(
    BuildContext context, {
    required IconData icon,
    required String label,
    required String pageKey,
  }) {
    return Padding(
      padding: EdgeInsets.only(bottom: context.heightPercent(1)),
      child: GestureDetector(
        onTap: () => Get.to(() => const AncillaryPageScreen(), arguments: pageKey),
        child: Container(
          padding: EdgeInsets.symmetric(
            horizontal: context.getResponsiveSize(4),
            vertical: context.heightPercent(1.5),
          ),
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(14),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.03),
                blurRadius: 8,
                offset: const Offset(0, 3),
              ),
            ],
          ),
          child: Row(
            children: [
              Icon(
                icon,
                color: AppColors.primaryGold,
                size: context.getResponsiveSize(5.5),
              ),
              SizedBox(width: context.getResponsiveSize(3)),
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(
                    fontWeight: FontWeight.w600,
                    fontSize: context.getResponsiveSize(4),
                    color: AppColors.textDark,
                  ),
                ),
              ),
              Icon(
                Icons.chevron_right_rounded,
                color: AppColors.textMuted,
                size: context.getResponsiveSize(5),
              ),
            ],
          ),
        ),
      ),
    );
  }

}

class _DetailItem {
  final IconData icon;
  final String label;
  final String value;

  const _DetailItem({
    required this.icon,
    required this.label,
    required this.value,
  });
}
