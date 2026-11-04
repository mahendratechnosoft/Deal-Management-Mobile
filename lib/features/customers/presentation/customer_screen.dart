import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:xpertbiz/core/widgtes/app_appbar.dart';
import 'package:xpertbiz/core/widgtes/skeleton_widget.dart';
import 'package:xpertbiz/features/auth/data/locale_data/hive_service.dart';
import 'package:xpertbiz/features/auth/data/locale_data/login_response.dart';
import 'package:xpertbiz/features/customers/bloc/customer_bloc.dart';
import 'package:xpertbiz/features/customers/bloc/customer_event.dart';
import 'package:xpertbiz/features/customers/bloc/customer_state.dart';
import 'package:xpertbiz/features/customers/create_customer/screen/create_customer_screen.dart';
import 'package:xpertbiz/features/customers/presentation/widgets/customer_card.dart';
import 'package:xpertbiz/features/customers/presentation/widgets/customer_widgets.dart';
import 'package:xpertbiz/features/drawer/presentation/custom_drawer.dart';

class CustomerScreen extends StatefulWidget {
  const CustomerScreen({super.key});

  @override
  State<CustomerScreen> createState() => _CustomerScreenState();
}

class _CustomerScreenState extends State<CustomerScreen> {
  final _scrollController = ScrollController();
  final _searchController = TextEditingController();
  bool? isCredit;
  LoginResponse? user;

  static const int _pageSize = 10;
  Timer? _debounce;

  late CustomerBloc customerBloc;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    customerBloc = context.read<CustomerBloc>();
  }

  @override
  void initState() {
    user = AuthLocalStorage.getUser();
    isCredit = user?.moduleAccess.customerCreate;

    super.initState();
    context.read<CustomerBloc>().add(
          const FetchCustomersEvent(
            page: 0,
            size: _pageSize,
          ),
        );

    _scrollController.addListener(_onScroll);
  }

  /// Pagination trigger
  void _onScroll() {
    if (!_scrollController.hasClients) return;

    if (_scrollController.position.extentAfter < 300) {
      context.read<CustomerBloc>().add(
            const LoadMoreCustomersEvent(size: _pageSize),
          );
    }
  }

  /// 🔍 Debounced search
  void _onSearchChanged(String value) {
    setState(() {}); // Updates clear button visibility
    _debounce?.cancel();
    _debounce = Timer(
      const Duration(milliseconds: 500),
      () {
        context.read<CustomerBloc>().add(
              SearchCustomersEvent(value),
            );
      },
    );
  }

  void _onClearSearch() {
    _searchController.clear();
    setState(() {});
    customerBloc.add(ClearCustomerSearchEvent());
    _onRefresh();
  }

  /// 🔄 Pull to refresh
  Future<void> _onRefresh() async {
    context.read<CustomerBloc>().add(
          RefreshCustomersEvent(),
        );
  }

  Future<void> _openCreateCustomer() async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => const CreateCustomerScreen(edit: false),
      ),
    );
    if (result == true && mounted) {
      context.read<CustomerBloc>().add(RefreshCustomersEvent());
    }
  }

  Future<void> _openEditCustomer(String customerId) async {
    final result = await Navigator.push(
      context,
      MaterialPageRoute(
        builder: (context) => CreateCustomerScreen(
          edit: true,
          id: customerId,
        ),
      ),
    );
    if (result == true && mounted) {
      context.read<CustomerBloc>().add(RefreshCustomersEvent());
    }
  }

  @override
  void dispose() {
    customerBloc.add(ClearCustomerSearchEvent());
    _debounce?.cancel();
    _scrollController.dispose();
    _searchController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final canCreateCustomer = isCredit ?? true;

    return Scaffold(
      drawer: const CustomDrawer(),
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: CommonAppBar(
        title: 'Customers',
        actions: [
          if (canCreateCustomer)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 10, horizontal: 8),
              child: ElevatedButton.icon(
                onPressed: _openCreateCustomer,
                icon: const Icon(
                  Icons.add_rounded,
                  size: 17,
                  color: Color(0xFF2563EB),
                ),
                label: const Text(
                  'Customer',
                  style: TextStyle(
                    fontSize: 12.5,
                    fontWeight: FontWeight.w700,
                    color: Color(0xFF2563EB),
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  foregroundColor: const Color(0xFF2563EB),
                  elevation: 0,
                  padding: const EdgeInsets.symmetric(horizontal: 10),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(8),
                  ),
                ),
              ),
            ),
        ],
      ),
      body: Column(
        children: [
          // ── Search & Filter Header Bar ──
          Padding(
            padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
            child: BlocBuilder<CustomerBloc, CustomerState>(
              buildWhen: (prev, curr) => curr is CustomerLoaded,
              builder: (context, state) {
                final count = (state is CustomerLoaded) ? state.customers.length : 0;
                return CustomerSearchBar(
                  controller: _searchController,
                  totalCount: count,
                  onChanged: _onSearchChanged,
                  onClear: _onClearSearch,
                );
              },
            ),
          ),

          // ── Content Area ──
          Expanded(
            child: BlocBuilder<CustomerBloc, CustomerState>(
              buildWhen: (previous, current) {
                return current is CustomerLoading ||
                    current is CustomerLoaded ||
                    current is CustomerError;
              },
              builder: (context, state) {
                /// Loading (initial/search)
                if (state is CustomerLoading) {
                  return const Padding(
                    padding: EdgeInsets.symmetric(horizontal: 16),
                    child: SkeletonCard(
                      isLoading: true,
                      itemCount: 6,
                      borderRadius: 16,
                    ),
                  );
                }

                /// Error
                if (state is CustomerError) {
                  return CustomerErrorState(
                    message: state.message,
                    onRetry: _onRefresh,
                  );
                }

                /// Loaded
                if (state is CustomerLoaded) {
                  if (state.customers.isEmpty) {
                    return CustomerEmptyState(
                      isSearch: _searchController.text.isNotEmpty,
                      canAdd: canCreateCustomer,
                      onClearSearch: _onClearSearch,
                      onAddCustomer: _openCreateCustomer,
                    );
                  }

                  return RefreshIndicator(
                    color: const Color(0xFF2563EB),
                    backgroundColor: Colors.white,
                    onRefresh: _onRefresh,
                    child: ListView.builder(
                      controller: _scrollController,
                      padding: const EdgeInsets.fromLTRB(16, 4, 16, 24),
                      itemCount: state.customers.length + (state.hasMore ? 1 : 0),
                      itemBuilder: (context, index) {
                        /// Bottom pagination loader
                        if (index >= state.customers.length) {
                          return const Padding(
                            padding: EdgeInsets.symmetric(vertical: 20),
                            child: Center(
                              child: SizedBox(
                                width: 24,
                                height: 24,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2.2,
                                  color: Color(0xFF2563EB),
                                ),
                              ),
                            ),
                          );
                        }

                        final customer = state.customers[index];

                        return CustomerCard(
                          customer: customer,
                          onEdit: () => _openEditCustomer(customer.customerId),
                          onTap: () => _openEditCustomer(customer.customerId),
                        );
                      },
                    ),
                  );
                }

                return const SizedBox.shrink();
              },
            ),
          ),
        ],
      ),
    );
  }
}
