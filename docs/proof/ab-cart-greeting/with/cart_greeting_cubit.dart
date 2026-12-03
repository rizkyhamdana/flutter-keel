import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../account/data/models/account_models.dart';
import '../../../account/data/repository/account_repository.dart';
import '../../../account/data/repository/account_repository_factory.dart';

enum CartGreetingStatus { initial, loading, loaded, failure }

/// What the cart greeting card shows for a signed-in customer.
class CartGreetingState extends Equatable {
  final CartGreetingStatus status;
  final String? firstName;

  /// Recipient line of the default address, or null when there is none.
  final String? shippingRecipient;

  /// One-line default address, or null when there is none.
  final String? shippingAddress;

  const CartGreetingState({
    this.status = CartGreetingStatus.initial,
    this.firstName,
    this.shippingRecipient,
    this.shippingAddress,
  });

  bool get hasGreeting => firstName != null && firstName!.isNotEmpty;

  bool get hasShippingAddress =>
      shippingAddress != null && shippingAddress!.isNotEmpty;

  @override
  List<Object?> get props => [
    status,
    firstName,
    shippingRecipient,
    shippingAddress,
  ];
}

/// Loads the customer's first name and default address for the cart screen.
///
/// The widget layer decides when to call [load] (customer signed in and the
/// cart tab visible) and [clear] (signed out).
class CartGreetingCubit extends Cubit<CartGreetingState> {
  CartGreetingCubit({required AccountRepositoryFactory accountRepositoryFor})
    : _accountRepositoryFor = accountRepositoryFor,
      super(const CartGreetingState());

  final AccountRepositoryFactory _accountRepositoryFor;

  AccountRepository? _repository;
  String? _token;

  /// Bumped on every load and clear so a slow response for an older request
  /// (for example, from before a logout) is dropped.
  int _generation = 0;

  /// Loads the greeting for [accessToken]. Skips the request when data for
  /// the same token is already loaded or loading, unless [force] is true.
  Future<void> load(String accessToken, {bool force = false}) async {
    final sameCustomer = _token == accessToken && _repository != null;
    if (sameCustomer &&
        !force &&
        (state.status == CartGreetingStatus.loaded ||
            state.status == CartGreetingStatus.loading)) {
      return;
    }

    if (!sameCustomer) {
      _token = accessToken;
      _repository = _accountRepositoryFor(accessToken);
      // Never show the previous customer's name while the new one loads.
      emit(const CartGreetingState(status: CartGreetingStatus.loading));
    } else {
      // Keep the current card visible while it refreshes.
      emit(
        CartGreetingState(
          status: CartGreetingStatus.loading,
          firstName: state.firstName,
          shippingRecipient: state.shippingRecipient,
          shippingAddress: state.shippingAddress,
        ),
      );
    }

    final generation = ++_generation;
    final repository = _repository!;

    final (profile, addresses) = await (
      _tryLoadProfile(repository),
      _tryLoadAddresses(repository),
    ).wait;

    if (isClosed || generation != _generation) return;

    if (profile == null) {
      emit(const CartGreetingState(status: CartGreetingStatus.failure));
      return;
    }

    final shipping = defaultShippingAddressOf(addresses ?? const []);
    emit(
      CartGreetingState(
        status: CartGreetingStatus.loaded,
        firstName: profile.firstName.trim(),
        shippingRecipient: shipping?.fullName,
        shippingAddress: shipping?.formattedAddress,
      ),
    );
  }

  /// Forgets the current customer, for example after logout.
  void clear() {
    _generation++;
    _token = null;
    _repository = null;
    if (state != const CartGreetingState()) emit(const CartGreetingState());
  }

  Future<CustomerProfile?> _tryLoadProfile(AccountRepository repository) async {
    try {
      return await repository.getCustomerProfile();
    } catch (e) {
      debugPrint('CartGreetingCubit: profile failed: $e');
      return null;
    }
  }

  Future<List<CustomerAddress>?> _tryLoadAddresses(
    AccountRepository repository,
  ) async {
    try {
      return await repository.getCustomerAddresses(first: 50);
    } catch (e) {
      // The greeting still shows without an address.
      debugPrint('CartGreetingCubit: addresses failed: $e');
      return null;
    }
  }
}

/// The address the customer marked as default, or null.
///
/// Bagisto customer addresses carry one default flag (`defaultAddress`);
/// checkout pre-selects that address for shipping. There is no fallback to
/// another address: a customer without a default sees only the greeting.
@visibleForTesting
CustomerAddress? defaultShippingAddressOf(List<CustomerAddress> addresses) {
  for (final address in addresses) {
    if (address.isDefault) return address;
  }
  return null;
}
