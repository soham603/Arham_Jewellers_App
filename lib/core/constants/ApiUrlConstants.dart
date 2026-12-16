class ApiUrlConstants {
  static const String API_KEY = String.fromEnvironment(
    'API_KEY',
    defaultValue: 'c5d01fb4b102434d239a8ee050a2f8719586bf51a12e5205e2d52b6139309c7c',
  );

  static const String BASE_URL = String.fromEnvironment(
    'API_BASE_URL',
    defaultValue: 'https://api.ratneshgold.com',
  );

  static const String USER_LOGIN = '/api/v1/auth/user-login';
  static const String ADMIN_LOGIN = '/api/v1/auth/admin-login';
  static const String REGISTER = '/api/v1/auth/register';
  static const String REFRESH_TOKEN = '/api/v1/auth/refresh-token';
  static const String AUTH_LOGOUT = '/api/v1/auth/logout';
  static const String FORGOT_PASSWORD = '/api/v1/auth/forgot-password';
  static const String CHANGE_PASSWORD = '/api/v1/auth/change-password';
  static const String DELETE_ACCOUNT = '/api/v1/auth/account';
  static const String EDIT_PROFILE = '/api/v1/auth/edit-profile';
  static const String USER_PROFILE = '/api/v1/auth/me';
  static const String ADMIN_RESET_PASSWORD = '/api/v1/admin-access/admin-reset-password';
  static const String DEVICE_CHANGE_REQUEST = '/api/v1/auth/device-change-request';
  static const String DEVICE_CHANGE_REQUEST_ACTION = '/api/v1/auth/device-change-request/action';

  static const String PRODUCTS_GET_ALL = '/api/v1/products/get-all';
  static const String PRODUCTS_SEARCH = '/api/v1/products/search';
  static const String PRODUCTS_CREATE_ORDER = '/api/v1/products/create-order';
  static const String PRODUCTS_USER_ALL_ORDERS = '/api/v1/products/get-userAllOrders';
  static String productsUpdate(String id) => '/api/v1/products/update/$id';

  static const String PRODUCTS_MISSING_IMAGES = '/api/v1/products/missing-images';
  static String productSyncMissingImage(String id) => '/api/v1/products/sync-missing-image/$id';

  static const String PRODUCTS_ALPHA_SYNC = '/api/v1/products/alpha-sync-products';
  static const String PRODUCTS_ALPHA_FULL_SYNC = '/api/v1/products/alpha-full-sync';
  static const String PRODUCTS_SYNC_STATUS = '/api/v1/products/sync-status';

  static const String CATEGORY_GET_ALL = '/api/v1/category/get-All';
  static const String CATEGORY_CREATE = '/api/v1/category/create';
  static String categoryEdit(String id) => '/api/v1/category/edit/$id';
  static String categoryDelete(String id) => '/api/v1/category/delete/$id';
  static String categoryRestore(String id) => '/api/v1/category/restore/$id';

  static const String CAROUSEL_GET_ALL = '/api/v1/carousel/get-All';
  static const String CAROUSEL_CREATE = '/api/v1/carousel/create';
  static String carouselEdit(String id) => '/api/v1/carousel/edit/$id';
  static String carouselDelete(String id) => '/api/v1/carousel/delete/$id';
  static String carouselRestore(String id) => '/api/v1/carousel/restore/$id';

  static const String LIVE_RATE_CURRENT = '/api/v1/live-rate/current';
  static const String LIVE_RATE_UPDATE = '/api/v1/live-rate/update';
  static const String LIVE_RATE_HISTORY = '/api/v1/live-rate/history';
  static const String LIVE_RATE_STATISTICS = '/api/v1/live-rate/statistics';

  static const String CUSTOM_ORDER_CREATE = '/api/v1/orders/custom-order';
  static String customOrderModify(String orderId) => '/api/v1/orders/custom-order/$orderId';
  static String customOrderDelete(String orderId) => '/api/v1/orders/custom-order/$orderId';

  static const String PDF_CATALOG_ACTIVE = '/api/v1/pdf-catalog/active';
  static const String PDF_CATALOG_GET_ALL = '/api/v1/pdf-catalog/get-All';
  static const String PDF_CATALOG_CREATE = '/api/v1/pdf-catalog/create';
  static String pdfCatalogDelete(String id) => '/api/v1/pdf-catalog/delete/$id';
  static String pdfCatalogEdit(String id) => '/api/v1/pdf-catalog/edit/$id';
  static String pdfCatalogTogglePage(String pageId) => '/api/v1/pdf-catalog/page/$pageId';

  static const String ADMIN_ORDER_GET_ALL = '/api/v1/admin-order/get-AllOrders';
  static const String ADMIN_ORDER_ACTION = '/api/v1/admin-order/order-action';
  static const String ADMIN_CUSTOM_ORDER_ACTION = '/api/v1/admin-order/custom-order/action';

  static const String ADMIN_ACCESS_GET_ALL = '/api/v1/admin-access/get-all-access';
  static const String ADMIN_ACCESS_HANDLE = '/api/v1/admin-access/handle-access';
  static const String ADMIN_ACCESS_GET_ALL_USERS = '/api/v1/admin-access/get-all-users';
  static const String CREATE_ADMIN = '/api/v1/admin-access/create-admin';
  static const String REMOVE_ADMIN = '/api/v1/admin-access/remove-admin';
  static const String ADMIN_ACCESS_TOGGLE_RETAILER = '/api/v1/admin-access/toggle-retailer';
  static const String ADMIN_ACCESS_TOGGLE_SHARE_ACCESS = '/api/v1/admin-access/toggle-share-access';
  static const String ADMIN_ACCESS_UPDATE_USER_ACTIVATION = '/api/v1/admin-access/update-user-activation';
  static const String DEVELOPER_SESSIONS = '/api/v1/admin-access/developer-sessions';
  static const String DEVELOPER_ACCOUNT = '/api/v1/admin-access/developer-account';
  static const String PASSWORD_RESET_REQUESTS = '/api/v1/admin-access/password-reset-requests';
  static const String PASSWORD_RESET_REQUEST_ACTION = '/api/v1/admin-access/password-reset-requests/action';

  static const String ACTIVITY_LOGS = '/api/v1/admin-access/activity-logs';
  static const String ACTIVITY_LOG_BY_ID = ACTIVITY_LOGS;
  static String activityLogDetail(String id) => '$ACTIVITY_LOG_BY_ID/$id';
  static const String SYNC_LOGS = '/api/v1/admin-access/sync-logs';
  static const String SYNC_LOG_CONTENT = SYNC_LOGS;
  static String syncLogFile(String name) => '$SYNC_LOG_CONTENT/$name';

  static String ancillaryGetPage(String page) => '/api/v1/ancillary/get-page/$page';
  static String ancillaryUpdatePage(String page) => '/api/v1/ancillary/update-page/$page';

  static const String CRAFTSMAN_GET_ALL = '/api/v1/craftsman/get-All';
  static const String CRAFTSMAN_IMPORT = '/api/v1/craftsman/import-AllData';
  static String craftsmanDelete(String id) => '/api/v1/craftsman/$id';
  static String craftsmanRestore(String id) => '/api/v1/craftsman/$id/restore';

  static const String NOTIFICATION_GET_ALL = '/api/v1/notifications/get-all';
  static const String NOTIFICATION_ACTION = '/api/v1/notifications/action';
  static const String NOTIFICATION_SEND = '/api/v1/notifications/send';
  static const String NOTIFICATION_HISTORY = '/api/v1/notifications/history';
  static const String NOTIFICATION_ELIGIBLE_USERS =
      '/api/v1/notifications/eligible-users';
  static const String NOTIFICATION_UPLOAD_IMAGE =
      '/api/v1/notifications/upload-image';

  static const String HOME_VIDEO = '/api/v1/home-video';
}
