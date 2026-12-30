/// What each endpoint is for, shown in the debug log.
///
/// When a service calls a new endpoint, add it here. A test fails while one
/// is missing.
const Map<String, String> _purposes = {
  // Sign-in
  'POST /auth/login': 'Send an OTP to sign in or sign up',
  'POST /auth/verify-otp': 'Check the OTP, then sign in or start sign-up',
  'POST /auth/complete-signup': 'Create the account and sign in',
  'POST /auth/refresh': 'Get a new access token',
  'POST /auth/logout': 'Sign out',
  'GET /auth/me': 'Load the signed-in user',
  'PUT /auth/me': 'Save the brand’s name',

  // Catalog and support
  'GET /catalog': 'Load niches, service types, languages and states',
  'GET /discovery/filters': 'Load the cities for the search filter',
  'GET /contact': 'Load the support contact details',
  'POST /contact': 'Send a message to support',

  // Finding creators
  'GET /discovery/creators': 'Load or search the list of creators',
  'GET /discovery/creators/:id': 'Load one creator’s profile',
  'GET /discovery/creators/:id/reviews': 'Load a creator’s reviews',

  // The feed
  'GET /feed': 'Load the feed',
  'GET /feed/rail': 'Load the accounts above the feed',
  'PUT /engagement/:id/:id/like': 'Like a post',
  'DELETE /engagement/:id/:id/like': 'Take back a like',
  'PUT /engagement/:id/:id/save': 'Save a post',
  'DELETE /engagement/:id/:id/save': 'Take a post out of the saved ones',
  'PUT /follows/:id': 'Follow an account',
  'DELETE /follows/:id': 'Unfollow an account',

  // Cart and payment
  'GET /cart': 'Load the cart',
  'POST /cart/items': 'Add a service to the cart',
  'DELETE /cart/items/:id': 'Remove a service from the cart',
  'POST /checkout': 'Start paying for the cart',
  'GET /checkout/:id': 'Check a payment’s status',
  'POST /checkout/:id/mock-pay': 'Pay with the test gateway',
  'POST /checkout/:id/verify': 'Confirm the Razorpay payment',
  'GET /receipts/:id': 'Load a payment receipt',

  // Campaigns, for brands
  'POST /campaigns': 'Post a new campaign',
  'GET /campaigns/mine': 'Load the brand’s campaigns',
  'GET /campaigns/mine/:id': 'Load one campaign and its applications',
  'PUT /campaigns/mine/:id': 'Save changes to a campaign',
  'POST /campaigns/mine/:id/close': 'Close a campaign',
  'PATCH /campaigns/applications/:id': 'Shortlist or reject an application',
  'POST /campaigns/applications/:id/hire': 'Hire the creator who applied',

  // Campaigns, for creators
  'GET /campaigns/open': 'Load campaigns to apply to',
  'GET /campaigns/open/:id': 'Load one open campaign',
  'POST /campaigns/open/:id/applications': 'Apply to a campaign',
  'GET /campaigns/my-applications': 'Load the creator’s applications',
  'PUT /campaigns/my-applications/:id': 'Change an application',
  'POST /campaigns/my-applications/:id/withdraw': 'Withdraw an application',

  // Orders
  'GET /orders': 'Load orders and bookings',
  'GET /orders/:id': 'Load one order',
  'POST /orders/:id/accept': 'Accept a booking',
  'POST /orders/:id/decline': 'Decline a booking',
  'POST /orders/:id/uploads': 'Ask for a link to upload a draft file',
  'POST /orders/:id/drafts': 'Send a draft to the brand',
  'POST /orders/:id/live': 'Send the live post link',
  'POST /orders/:id/pay': 'Start paying the order’s balance',
  'POST /orders/:id/approve': 'Approve the draft',
  'POST /orders/:id/request-revision': 'Ask for changes to the draft',
  'POST /orders/:id/cancel': 'Cancel the order',
  'POST /orders/:id/review': 'Review the creator',
  'GET /orders/:id/drafts/:id/files/:id': 'Get a link to open a draft file',
  'GET /orders/:id/dispute': 'Load the order’s dispute',
  'POST /orders/:id/dispute': 'Open a dispute',
  'POST /orders/:id/dispute/messages': 'Reply in a dispute',

  // Notifications
  'GET /notifications': 'Load notifications',
  'GET /notifications/unread-count': 'Count unread notifications',
  'POST /notifications/:id/read': 'Mark a notification as read',
  'POST /notifications/read-all': 'Mark all notifications as read',

  // The creator's own account
  'GET /creators/me': 'Load the creator’s own profile',
  'PUT /creators/me': 'Save the creator’s profile',
  'POST /creators/me/submit': 'Send the profile for approval',
  'POST /creators/me/manual-verification': 'Ask for manual verification',
  'GET /creator-services/mine': 'Load the creator’s services',
  'POST /creator-services': 'Add a service',
  'PUT /creator-services/:id': 'Save changes to a service',
  'DELETE /creator-services/:id': 'Remove a service',
  'PATCH /creator-services/:id/status': 'Pause or resume a service',
  'GET /instagram/status': 'Check the Instagram connection',
  'GET /instagram/connect': 'Get the Instagram sign-in link',
  'GET /instagram/callback': 'Finish connecting the demo Instagram account',
  'POST /instagram/sync': 'Update numbers from Instagram',
  'POST /instagram/disconnect': 'Disconnect Instagram',
  'GET /payouts/account': 'Load the payout account',
  'PUT /payouts/account': 'Save the payout account',
  'GET /payouts/earnings': 'Load earnings',
};

final _patterns = [
  for (final MapEntry(:key, :value) in _purposes.entries)
    (
      method: key.split(' ')[0],
      parts: key.split(' ')[1].split('/'),
      purpose: value,
    ),
];

/// The endpoint a call went to, with ids written as `:id` so calls for
/// different records count as the same API, and what it is for.
({String path, String? purpose}) describeEndpoint(String method, String path) {
  final parts = path.split('/');
  ({List<String> parts, String purpose})? best;
  var bestIds = parts.length + 1;
  for (final pattern in _patterns) {
    if (pattern.method != method || pattern.parts.length != parts.length) {
      continue;
    }
    var ids = 0;
    var matches = true;
    for (var i = 0; i < parts.length && matches; i++) {
      if (pattern.parts[i] == ':id') {
        ids++;
      } else {
        matches = pattern.parts[i] == parts[i];
      }
    }
    // `/campaigns/mine` is itself, not a campaign whose id is "mine".
    if (matches && ids < bestIds) {
      best = (parts: pattern.parts, purpose: pattern.purpose);
      bestIds = ids;
    }
  }
  return (path: best?.parts.join('/') ?? path, purpose: best?.purpose);
}
