import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';

import '../../../../core/theme/app_theme.dart';
import '../../../../l10n/app_localizations.dart';
import '../../../auth/presentation/bloc/auth_bloc.dart';
import '../bloc/cart_greeting_cubit.dart';

/// Small card at the top of the cart that greets a signed-in customer by
/// first name and shows their default shipping address, if they have one.
///
/// Guests never see it. Needs a [CartGreetingCubit] and the app [AuthBloc]
/// above it. Data is (re)loaded each time the cart tab becomes visible.
class CartGreetingCard extends StatefulWidget {
  /// Whether the cart tab is the visible tab.
  final bool isActive;

  const CartGreetingCard({super.key, this.isActive = true});

  @override
  State<CartGreetingCard> createState() => _CartGreetingCardState();
}

class _CartGreetingCardState extends State<CartGreetingCard> {
  @override
  void initState() {
    super.initState();
    _sync(context.read<AuthBloc>().state);
  }

  @override
  void didUpdateWidget(CartGreetingCard oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (!oldWidget.isActive && widget.isActive) {
      // Refresh on every visit so address book edits show up.
      _sync(context.read<AuthBloc>().state, force: true);
    }
  }

  void _sync(AuthState authState, {bool force = false}) {
    final cubit = context.read<CartGreetingCubit>();
    if (authState is AuthAuthenticated) {
      if (widget.isActive) cubit.load(authState.token, force: force);
    } else if (authState is AuthUnauthenticated) {
      cubit.clear();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isSignedIn = context.select<AuthBloc, bool>(
      (bloc) => bloc.state is AuthAuthenticated,
    );

    return BlocListener<AuthBloc, AuthState>(
      listenWhen: (previous, current) =>
          current is AuthUnauthenticated ||
          (current is AuthAuthenticated &&
              (previous is! AuthAuthenticated ||
                  previous.token != current.token)),
      listener: (context, authState) => _sync(authState),
      child: BlocBuilder<CartGreetingCubit, CartGreetingState>(
        builder: (context, state) {
          if (!isSignedIn || !state.hasGreeting) {
            return const SizedBox.shrink();
          }
          return _GreetingCardBody(state: state);
        },
      ),
    );
  }
}

class _GreetingCardBody extends StatelessWidget {
  final CartGreetingState state;

  const _GreetingCardBody({required this.state});

  @override
  Widget build(BuildContext context) {
    final l10n = AppLocalizations.of(context)!;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final primaryText = isDark ? AppColors.neutral200 : AppColors.neutral900;
    final secondaryText = isDark ? AppColors.neutral400 : AppColors.neutral500;

    return Container(
      key: const ValueKey('cart_greeting_card'),
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(20, 8, 20, 0),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: isDark ? AppColors.neutral800 : AppColors.neutral100,
        borderRadius: BorderRadius.circular(10),
        border: Border.all(
          color: isDark ? AppColors.neutral700 : AppColors.neutral200,
        ),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            l10n.cartGreetingHello(state.firstName!),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              fontFamily: 'Roboto',
              fontSize: 16,
              fontWeight: FontWeight.w600,
              color: primaryText,
            ),
          ),
          if (state.hasShippingAddress) ...[
            const SizedBox(height: 8),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.only(top: 1),
                  child: Icon(
                    Icons.local_shipping_outlined,
                    size: 18,
                    color: secondaryText,
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        l10n.cartGreetingDefaultShippingAddress,
                        style: TextStyle(
                          fontFamily: 'Roboto',
                          fontSize: 12,
                          fontWeight: FontWeight.w500,
                          color: secondaryText,
                        ),
                      ),
                      const SizedBox(height: 2),
                      if (state.shippingRecipient?.isNotEmpty ?? false)
                        Text(
                          state.shippingRecipient!,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: TextStyle(
                            fontFamily: 'Roboto',
                            fontSize: 14,
                            fontWeight: FontWeight.w500,
                            color: primaryText,
                          ),
                        ),
                      Text(
                        state.shippingAddress!,
                        maxLines: 2,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontFamily: 'Roboto',
                          fontSize: 14,
                          fontWeight: FontWeight.w400,
                          color: primaryText,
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
