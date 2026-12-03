import 'package:equatable/equatable.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../account/data/models/account_models.dart';
import '../../../account/data/repository/account_repository.dart';

/// What the cart's customer card shows: the signed-in customer's first name
/// and their default address, both read from their account.
class CartCustomerState extends Equatable {
  final bool loaded;
  final String? firstName;
  final CustomerAddress? defaultAddress;

  const CartCustomerState({
    this.loaded = false,
    this.firstName,
    this.defaultAddress,
  });

  /// True when there is anything worth showing.
  bool get hasContent =>
      (firstName != null && firstName!.isNotEmpty) || defaultAddress != null;

  @override
  List<Object?> get props => [loaded, firstName, defaultAddress];
}

class CartCustomerCubit extends Cubit<CartCustomerState> {
  final AccountRepository repository;

  CartCustomerCubit({required this.repository})
    : super(const CartCustomerState());

  /// Loads the profile and addresses in parallel. A failure in one does not
  /// hide the other; a failed reload keeps what was already shown.
  Future<void> load() async {
    final results = await Future.wait<Object?>([
      _orNull(repository.getCustomerProfile),
      _orNull(() => repository.getCustomerAddresses(first: 20)),
    ]);
    if (isClosed) return;

    final profile = results[0] as CustomerProfile?;
    final addresses = results[1] as List<CustomerAddress>?;

    emit(
      CartCustomerState(
        loaded: true,
        firstName: profile != null
            ? profile.firstName.trim()
            : state.firstName,
        defaultAddress: addresses != null
            ? defaultShippingAddressOf(addresses)
            : state.defaultAddress,
      ),
    );
  }

  Future<T?> _orNull<T>(Future<T> Function() call) async {
    try {
      return await call();
    } catch (e) {
      debugPrint('CartCustomerCubit: $e');
      return null;
    }
  }
}

/// The address the customer marked as default, which checkout also uses as
/// the shipping address. Returns null when none is marked, rather than
/// guessing with the first address.
CustomerAddress? defaultShippingAddressOf(List<CustomerAddress> addresses) {
  for (final address in addresses) {
    if (address.isDefault) return address;
  }
  return null;
}
