import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/graphql/graphql_client.dart';
import '../../../../core/theme/app_theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../account/data/repository/account_repository.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../bloc/cart_customer_cubit.dart';

/// Shows the customer card at the top of the cart for a signed-in customer,
/// and nothing for guests.
class CartCustomerSection extends StatelessWidget {
  final bool isActive;

  /// Builds the account repository for a token. Tests pass a fake.
  final AccountRepository Function(String token)? repositoryForToken;

  const CartCustomerSection({
    super.key,
    this.isActive = true,
    this.repositoryForToken,
  });

  @override
  Widget build(BuildContext context) {
    final authBloc = context.read<AuthBloc?>();
    if (authBloc == null) return const SizedBox.shrink();

    return BlocBuilder<AuthBloc, AuthState>(
      bloc: authBloc,
      buildWhen: (previous, current) =>
          _tokenOf(previous) != _tokenOf(current),
      builder: (context, state) {
        final token = _tokenOf(state);
        if (token == null) return const SizedBox.shrink();
        return CartCustomerCard(
          // A new token means a different customer: start from scratch.
          key: ValueKey(token),
          isActive: isActive,
          createRepository: () =>
              repositoryForToken?.call(token) ??
              AccountRepository(
                client: GraphQLClientProvider.authenticatedClient(token).value,
              ),
        );
      },
    );
  }

  static String? _tokenOf(AuthState state) =>
      state is AuthAuthenticated && state.token.isNotEmpty ? state.token : null;
}

/// Greets the customer by first name and shows their default shipping
/// address. Loads both when created and again each time the cart tab
/// becomes visible, so a change made in the account shows up here.
class CartCustomerCard extends StatefulWidget {
  final bool isActive;
  final AccountRepository Function() createRepository;

  const CartCustomerCard({
    super.key,
    required this.isActive,
    required this.createRepository,
  });

  @override
  State<CartCustomerCard> createState() => _CartCustomerCardState();
}

class _CartCustomerCardState extends State<CartCustomerCard> {
  late final CartCustomerCubit _cubit;

  @override
  void initState() {
    super.initState();
    _cubit = CartCustomerCubit(repository: widget.createRepository());
    if (widget.isActive) _cubit.load();
  }

  @override
  void didUpdateWidget(CartCustomerCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.isActive && widget.isActive) _cubit.load();
  }

  @override
  void dispose() {
    _cubit.close();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocBuilder<CartCustomerCubit, CartCustomerState>(
      bloc: _cubit,
      builder: (context, state) {
        if (!state.hasContent) return const SizedBox.shrink();
        return _CustomerCardBody(state: state);
      },
    );
  }
}

class _CustomerCardBody extends StatelessWidget {
  final CartCustomerState state;

  const _CustomerCardBody({required this.state});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final firstName = state.firstName;
    final address = state.defaultAddress;
    final secondaryColor = isDark ? AppColors.neutral400 : AppColors.neutral500;

    return Container(
      key: const ValueKey('cart_customer_card'),
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(20, 8, 20, 0),
      padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
      decoration: BoxDecoration(
        color: isDark ? AppColors.neutral800 : AppColors.neutral100,
        borderRadius: BorderRadius.circular(10),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (firstName != null && firstName.isNotEmpty)
            Text(
              l10n.cartGreeting(firstName),
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: TextStyle(
                fontFamily: 'Roboto',
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: isDark ? AppColors.neutral200 : AppColors.neutral900,
              ),
            ),
          if (address != null) ...[
            if (firstName != null && firstName.isNotEmpty)
              const SizedBox(height: 6),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 1),
                  child: Icon(
                    Icons.location_on_outlined,
                    size: 16,
                    color: secondaryColor,
                  ),
                ),
                const SizedBox(width: 6),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.accountShippingAddress,
                        style: TextStyle(
                          fontFamily: 'Roboto',
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: secondaryColor,
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        address.formattedAddress,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Roboto',
                          fontSize: 14,
                          color: isDark
                              ? AppColors.neutral300
                              : AppColors.neutral900,
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
