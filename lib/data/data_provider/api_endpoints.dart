abstract final class ApiEndpoints {
  // =========================
  // AUTH
  // =========================
  static const setOtp = '/user/setOTP';
  static const register = '/user/register';
  static const logout = '/user/logout';
  static const userInfo = '/user';
  static const forgotPassword = '/user/fogotPassWord';

  // =========================
  // USER
  // =========================
  static const login = '/user/login';
  static const updateStaff = '/user/update-staff';
  static const updateUser = '/user/updateUser';
  static const userListStaff = '/user/listStaff';
  static const userListAllKtv = '/user/listAllKTV';
  static const userSupport = '/user/support';
  static const userCheck = '/user/check';
  static const userNearest = '/user/nearest';
  static const userListSupporters = '/user/listSupporters';
  static const userLikeStaff = '/user/likeStaff';
  static const userUnlikeStaff = '/user/unlikeStaff';
  static const userRegister = '/user/register';
  static const userAddress = '/userAddress';
  static const userSearchList = '/user/searchUser_list';
  static const userSearch = '/user/searchUser';
  static const userChangePassword = '/user/changePassWord';
  static const updateLiveAddress = '/user/updateLiveAddress';

  static String userById(Object? id) => '/user/$id';
  static String userProducts(Object? id) => '/user/listProduct/$id';
  static String userStaffDetail(Object? id) => '/user/staff-detail/$id';
  static String userHistory(Object? orderId) => '/user/history/$orderId';
  static String userDetailHistory(Object? orderId) =>
      '/user/detailHistory/$orderId';
  static String userUpdatePaymentStatus(Object? orderId) =>
      '/user/updatePaymentStatus/$orderId';
  static String userRate(Object? userId, Object? orderId) =>
      '/user/rate/$userId/$orderId';

  // =========================
  // USER FAVORITES
  // =========================
  static const userFavorites = '/user/listFavorite';
  static const userFavoriteAdd = '/user/addFavorite';
  static const userFavoriteRemove = '/user/unFavorite';

  // =========================
  // NOTIFICATION
  // =========================
  static const notificationList = '/notifications';
  static const notificationBadge = '/notifications/badge';
  static const notificationMarkAsRead = '/notifications/markAsRead';

  // =========================
  // SETTING / BANNER
  // =========================
  static const banners = '/setting/banner';

  // =========================
  // BLOG
  // =========================
  static const blogs = '/blog/list';
  static const geyserBlogs =
      'https://geysereco.com/api/blogs/category/san-pham-dich-vu-2';

  // =========================
  // SERVICE
  // =========================
  static const services = '/service';

  // =========================
  // UPLOAD
  // =========================
  static const uploadImage = '/uploadImage';
  static const orderUploadImage = '/socbay/order/upload-image';
  static const uploadPaymentProof = '/socbay/order-payments/upload-proof';

  // =========================
  // PRODUCT
  // =========================
  static const products = '/product';
  static const productListAll = '/product/listActiveProduct';
  static const productSearch = '/product/search';
  static const productListCate = '/product/listCate';

  static String getProductByBarcode(String barcode) =>
      '/product/getProductByBarcode/$barcode';

  static String productById(Object? id) => '/product/$id';

  // =========================
  // PRODUCT CATEGORY
  // =========================
  static const productCategory = '/product-category';

  static String productCategoryById(Object? id) => '/product-category/$id';

  // =========================
  // GIFT
  // =========================
  static const gifts = '/gift';
  static const giftReceive = '/gift/receive';

  static String giftList({bool isReceiveList = false}) =>
      isReceiveList ? '/gift/listReceive' : gifts;

  // =========================
  // FEEDBACK
  // =========================
  static const feedbacks = '/socbay/feedbacks';

  static String feedbacksByStaff(Object? staffId) =>
      '/socbay/feedbacks/get-list-feedback-by-staff/$staffId';
  static String feedbackById(Object? feedbackId) =>
      '/socbay/feedbacks/$feedbackId';
  static String feedbackUpdate(Object? feedbackId) =>
      '/socbay/feedbacks/update/$feedbackId';

  // =========================
  // TASK
  // =========================
  static const tasks = '/socbay/tasks';
  static const allTasks = '/socbay/tasks/all';
  static const contactedTasks = '/socbay/tasks/contacted';
  static String acceptContactedTasks(Object? id) => '/socbay/tasks/accept/$id';
  static const taskCreate = '/socbay/tasks/them';
  static const taskDelete = '/socbay/tasks/xoa';
  static const tasksPending = '/socbay/tasks/ton-dong';
  static const tasksTimeline = '/socbay/tasks/timeline';

  static String tasksByCustomer(Object? customerId) =>
      '/socbay/tasks/customer/$customerId';
  static String taskById(Object? id) => '/socbay/tasks/$id';
  static String taskEdit(Object? id) => '/socbay/tasks/edit/$id';

  // =========================
  // RENT TASK
  // =========================
  static const rentTasks = '/socbay/rent-tasks';
  static const allRentTasks = '/socbay/rent-tasks/all';
  static const rentTaskCreate = '/socbay/rent-tasks/them';
  static const rentTaskDelete = '/socbay/rent-tasks/xoa';
  static const rentTasksPending = '/socbay/rent-tasks/ton-dong';

  static String rentTasksByCustomer(Object? customerId) =>
      '/socbay/rent-tasks/customer/$customerId';
  static String rentTaskById(Object? id) => '/socbay/rent-tasks/$id';
  static String rentTaskEdit(Object? id) => '/socbay/rent-tasks/edit/$id';

  // =========================
  // ORDER
  // =========================
  static const orderCreate = '/socbay/order/them';
  static const orderSaveRepair = '/socbay/order/create-service-order';
  static const orderByPhone = '/socbay/order/phone';
  static const listOrderRatingByStaff =
      '/socbay/order/get-list-order-rating-by-staff';

  static String orderListByCustomer(Object? customerId) =>
      '/socbay/order/list-order-by-customer/$customerId';
  static String orderListStaff(Object? staffId) =>
      '/socbay/order/order-list-staff/$staffId';
  static String orderListBySale(Object? saleId) =>
      '/socbay/order/order-list-bySale/$saleId';
  static String orderSalesIncome(Object? userId) =>
      '/socbay/order/sales-income/$userId';
  static String orderSalesIncomeBySale(Object? userId) =>
      '/socbay/order/sales-income-bySale/$userId';
  static String orderLastReplaceFilterCore(Object? userId) =>
      '/socbay/order/last-replace-filter-core/$userId';
  static const orderPaymentReceipts = '/socbay/order-payments/receipts';
  static String orderPaymentReceiptDetail(String billType, Object id) =>
      '/socbay/order-payments/receipts/$billType/$id';

  // =========================
  // Retail Order Warehouse
  // =========================
  static String listWarehouseByUser(Object? userId) =>
      '/riha/listWasehouseByUser/$userId';
  static const statisticalWarehouseHistory =
      '/riha/statisticalWarehouseHistory';
  static String exportWarehouse(Object? userId) =>
      '/riha/exportWasehouse/$userId';
  static String refundWarehouse(Object? id) => '/riha/warehouse_refund/$id';
  static String returnWarehouse(Object? id) => '/riha/returnWarehouse/$id';
  static const retailOrder = '/retailOrder';
  static const createRetailOrder = '/retailOrder/createRetailOrder';
  static String retailOrderShipConfirm(Object? id) =>
      '/retailOrderShip/$id/storeAssignmentImage';

  // =========================
  //    WHAREHOUSE
  // =========================
  static const listWarehouse = '/warehouses/list_warehouse';
  static String warehouseInvoice(Object? warehouseId) =>
      '/warehouses/$warehouseId';

  // =========================
  // KPI
  // =========================
  static const kpi = '/kpis';
  static String kpiByUser(Object? userId) => '/kpis/$userId';

  // =========================
  // WALLET
  // =========================
  static const wallet = '/socbay/wallet';
  static const walletTransactions = '/socbay/wallet/transactions';
  static const walletAdvance = '/socbay/wallet/advance';
  static const walletDeposit = '/socbay/wallet/deposit';
  static String deleteTransactions(Object? transactionId) =>
      '/socbay/wallet/transaction/$transactionId';

  // =========================
  // KTV COLLECTIONS (THU TIỀN HỘ)
  // =========================
  static const ktvCollections = '/socbay/ktv/collections';
  static String ktvCollectionDetail(String billType, Object id) =>
      '/socbay/ktv/collections/$billType/$id';
  static String ktvCollectionConfirm(String billType, Object id) =>
      '/socbay/ktv/collections/$billType/$id/confirm';
  static const ktvWallet = '/socbay/ktv/wallet';

  // =========================
  // DEBTS (QUẢN LÝ CÔNG NỢ SALE/ADMIN)
  // =========================
  static const debts = '/socbay/debts';
  static String debtDetail(String billType, Object id) =>
      '/socbay/debts/$billType/$id';
  static String debtApprove(String billType, Object id) =>
      '/socbay/debts/$billType/$id/approve';
  static String debtSupplementPayment(String billType, Object id) =>
      '/socbay/debts/$billType/$id/supplement-payment';
  static String debtAssignCollector(String billType, Object id) =>
      '/socbay/debts/$billType/$id/assign-collector';

  // =========================
  // LOCATION TRACK
  // =========================
  static const updateLocation = '/socbay/location/update';
  static const startTrip = '/socbay/location/trip/start';
  static const stopTrip = '/socbay/location/trip/stop';
}
