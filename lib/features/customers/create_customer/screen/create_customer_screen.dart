import 'dart:developer';
import 'package:dropdown_flutter/custom_dropdown.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:xpertbiz/core/utils/validators.dart';
import 'package:xpertbiz/core/widgtes/app_appbar.dart';
import 'package:xpertbiz/core/widgtes/app_snackbar.dart';
import 'package:xpertbiz/core/widgtes/app_text_field.dart';
import 'package:xpertbiz/features/Lead/create_lead_bloc.dart/create_bloc.dart';
import 'package:xpertbiz/features/Lead/create_lead_bloc.dart/create_event.dart';
import 'package:xpertbiz/features/Lead/create_lead_bloc.dart/create_state.dart';
import 'package:xpertbiz/features/Lead/presentation/widgets/helper_code.dart';
import 'package:xpertbiz/features/Lead/presentation/widgets/search_dropdown.dart';
import 'package:xpertbiz/features/auth/data/locale_data/hive_service.dart';
import 'package:xpertbiz/features/auth/data/locale_data/login_response.dart';
import 'package:xpertbiz/features/customers/create_customer/bloc/create_customer_bloc.dart';
import 'package:xpertbiz/features/customers/create_customer/bloc/create_customer_event.dart';
import 'package:xpertbiz/features/customers/create_customer/bloc/create_customer_state.dart';
import 'package:xpertbiz/features/customers/create_customer/bloc/model/customer_payload_model.dart';
import 'package:xpertbiz/features/customers/create_customer/bloc/model/update_customer_model.dart';

class CreateCustomerScreen extends StatefulWidget {
  final bool edit;
  final String? id;
  const CreateCustomerScreen({super.key, required this.edit, this.id});

  @override
  State<CreateCustomerScreen> createState() => _CreateCustomerScreenState();
}

class _CreateCustomerScreenState extends State<CreateCustomerScreen> {
  LoginResponse? user;
  bool? isEdit;

  final _formKey = GlobalKey<FormState>();
  final _controllers = <String, TextEditingController>{};
  late CreateCustomerBloc _customerBloc;
  late CreateLeadBloc _leadBloc;

  // Store location values separately
  String _selectedCountry = '';
  String _selectedState = '';
  String _selectedCity = '';

  // Use ValueNotifier for industry to force UI updates
  final ValueNotifier<String?> _industryNotifier = ValueNotifier<String?>(null);

  // Store IDs from API response
  String _adminId = '';
  String _userId = '';
  String _customerId = '';
  bool status = true;

  TextEditingController _getController(String key) {
    return _controllers.putIfAbsent(
      key,
      () => TextEditingController(),
    );
  }

  CustomDropdownDecoration _dropdownDecoration({bool hasError = false}) {
    return CustomDropdownDecoration(
      closedFillColor: Colors.white,
      closedBorder: Border.all(
        color: hasError ? const Color(0xFFEF4444) : const Color(0xFFCBD5E1),
        width: 1.1,
      ),
      closedBorderRadius: BorderRadius.circular(10),
      hintStyle: const TextStyle(
        color: Color(0xFF94A3B8),
        fontSize: 13,
        fontWeight: FontWeight.w400,
      ),
      headerStyle: const TextStyle(
        color: Color(0xFF0F172A),
        fontSize: 13.5,
        fontWeight: FontWeight.w500,
      ),
      listItemStyle: const TextStyle(
        color: Color(0xFF1E293B),
        fontSize: 13.5,
        fontWeight: FontWeight.w500,
      ),
    );
  }

  Widget _buildFieldLabel(String label, {bool isRequired = false}) {
    return Padding(
      padding: const EdgeInsets.only(left: 2, bottom: 6),
      child: RichText(
        text: TextSpan(
          text: label,
          style: const TextStyle(
            fontSize: 12,
            color: Color(0xFF334155),
            fontWeight: FontWeight.w600,
          ),
          children: isRequired
              ? [
                  const TextSpan(
                    text: ' *',
                    style: TextStyle(
                      color: Color(0xFFEF4444),
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ]
              : [],
        ),
      ),
    );
  }

  Widget _buildSectionCard({
    required IconData icon,
    required String title,
    required String subtitle,
    required List<Widget> children,
  }) {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: const Color(0xFFE2E8F0), width: 1.1),
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.03),
            blurRadius: 10,
            offset: const Offset(0, 4),
          ),
        ],
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.all(16),
            child: Row(
              children: [
                Container(
                  padding: const EdgeInsets.all(9),
                  decoration: BoxDecoration(
                    color: const Color(0xFFEFF6FF),
                    borderRadius: BorderRadius.circular(10),
                  ),
                  child: Icon(icon, size: 20, color: const Color(0xFF2563EB)),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        title,
                        style: const TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w700,
                          color: Color(0xFF0F172A),
                        ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        subtitle,
                        style: const TextStyle(
                          fontSize: 12,
                          color: Color(0xFF64748B),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
          const Divider(height: 1, thickness: 1, color: Color(0xFFF1F5F9)),
          Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: children,
            ),
          ),
        ],
      ),
    );
  }

  Widget _buildReadOnlyBanner() {
    return Container(
      margin: const EdgeInsets.only(bottom: 16),
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: const Color(0xFFFEF3C7),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: const Color(0xFFFCD34D)),
      ),
      child: const Row(
        children: [
          Icon(Icons.lock_outline_rounded, color: Color(0xFFB45309), size: 20),
          SizedBox(width: 10),
          Expanded(
            child: Text(
              'View-Only Mode: You have read-only access to customer details.',
              style: TextStyle(
                color: Color(0xFF92400E),
                fontSize: 12.5,
                fontWeight: FontWeight.w500,
              ),
            ),
          ),
        ],
      ),
    );
  }

  void _initializeControllersFromState(CreateCustomerState state) {
    if (state is GetCustomerLoadState) {
      final details = state.response;

      // Store IDs from response
      _adminId = details.adminId;
      _userId = details.userId;
      _customerId = details.customerId;
      status = details.status;

      // Store industry from response
      if (details.industry.isNotEmpty) {
        _industryNotifier.value = details.industry;
        _customerBloc.add(IndustrySelectedEvent(details.industry));
      }

      // Fill form fields
      _getController('companyName').text = details.companyName;
      _getController('email').text = details.email ?? '';
      _getController('primaryNumber').text = details.mobile;
      _getController('secondaryNumber').text = details.phone;
      _getController('website').text = details.website;
      _getController('revenue').text = details.revenue;
      _getController('streetAddress').text = details.billingStreet;
      _getController('zipCode').text = details.billingZipCode;
      _getController('gstin').text = details.gstin ?? '';
      _getController('pan').text = details.panNumber ?? '';
      _getController('description').text = details.description;

      // Initialize location values
      _selectedCountry = details.billingCountry;
      _selectedState = details.billingState;
      _selectedCity = details.billingCity;
    }
  }

  void _getDetails() {
    if (widget.edit && widget.id != null) {
      _customerBloc.add(GetCustomerEvent(id: widget.id!));
    }
  }

  void checkAccess() {
    if (widget.edit == true) {
      isEdit = user?.moduleAccess.customerEdit ?? true;
    } else {
      isEdit = user?.moduleAccess.customerCreate ?? true;
    }
  }

  @override
  void initState() {
    super.initState();
    user = AuthLocalStorage.getUser();
    _customerBloc = context.read<CreateCustomerBloc>();
    _leadBloc = context.read<CreateLeadBloc>();
    checkAccess();

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _getDetails();
      CreateLeadHelper.loadCountries(context);
    });
  }

  @override
  void dispose() {
    for (final controller in _controllers.values) {
      controller.dispose();
    }
    _industryNotifier.dispose();
    super.dispose();
  }

  void _onIndustryChanged(String? value) {
    if (value != null) {
      _industryNotifier.value = value;
      _customerBloc.add(IndustrySelectedEvent(value));
      log('UI selected industry: $value');
    }
  }

  void _onCountryChanged(CountryName? value) {
    if (value != null) {
      _leadBloc.add(CountrySelectedEvent(value));
      _selectedCountry = value.name;
    }
  }

  void _onStateChanged(StateName? value) {
    if (value != null) {
      _leadBloc.add(StateSelectedEvent(value));
      _selectedState = value.name;
    }
  }

  void _onCityChanged(CityName? value) {
    if (value != null) {
      _leadBloc.add(CitySelectedEvent(value));
      _selectedCity = value.name;
    }
  }

  void _updateCustomer() {
    if (_formKey.currentState?.validate() != true) return;

    final leadState = _leadBloc.state;
    String selectedCountry = '';
    String selectedState = '';
    String selectedCity = '';

    if (leadState is CreateLeadDataState) {
      selectedCountry = leadState.selectedCountry?.name ?? _selectedCountry;
      selectedState = leadState.selectedState?.name ?? _selectedState;
      selectedCity = leadState.selectedCity?.name ?? _selectedCity;
    } else {
      selectedCountry = _selectedCountry;
      selectedState = _selectedState;
      selectedCity = _selectedCity;
    }

    String industryValue = _industryNotifier.value ?? '';
    if (industryValue.isEmpty && _customerBloc.state is CustomerFormValid) {
      industryValue =
          (_customerBloc.state as CustomerFormValid).customerForm.industry ??
              '';
    }

    final payload = UpdateCustomerRequest(
      employeeId: null,
      customerId: _customerId.isNotEmpty ? _customerId : widget.id ?? '',
      adminId: _adminId,
      companyName: _getController('companyName').text.trim(),
      phone: _getController('secondaryNumber').text.trim(),
      mobile: _getController('primaryNumber').text.trim(),
      website: _getController('website').text.trim(),
      industry: industryValue,
      revenue: _getController('revenue').text.trim(),
      billingStreet: _getController('streetAddress').text.trim(),
      billingCity: selectedCity,
      billingState: selectedState,
      billingCountry: selectedCountry,
      billingZipCode: _getController('zipCode').text.trim(),
      shippingStreet: _getController('streetAddress').text.trim(),
      shippingCity: selectedCity,
      shippingState: selectedState,
      shippingCountry: selectedCountry,
      shippingZipCode: _getController('zipCode').text.trim(),
      description: _getController('description').text.trim(),
      status: status,
      userId: _userId,
      password: 0,
      loginEmail: '',
      active: true,
    );

    _customerBloc.add(UpdateCustomerEvent(request: payload));
  }

  void _onCreateCustomer() {
    if (_formKey.currentState?.validate() != true) return;

    final leadState = _leadBloc.state;
    String selectedCountry = '';
    String selectedState = '';
    String selectedCity = '';

    if (leadState is CreateLeadDataState) {
      selectedCountry = leadState.selectedCountry?.name ?? '';
      selectedState = leadState.selectedState?.name ?? '';
      selectedCity = leadState.selectedCity?.name ?? '';
    }

    String industryValue = _industryNotifier.value ?? '';
    if (industryValue.isEmpty && _customerBloc.state is CustomerFormValid) {
      industryValue =
          (_customerBloc.state as CustomerFormValid).customerForm.industry ??
              '';
    }

    final customerForm = CustomerFormModel(
      companyName: _getController('companyName').text.trim(),
      email: _getController('email').text.trim(),
      primaryNumber: _getController('primaryNumber').text.trim(),
      secondaryNumber: _getController('secondaryNumber').text.trim(),
      website: _getController('website').text.trim(),
      annualRevenue: _getController('revenue').text.trim(),
      streetAddress: _getController('streetAddress').text.trim(),
      zipCode: _getController('zipCode').text.trim(),
      country: selectedCountry,
      state: selectedState,
      city: selectedCity,
      industry: industryValue,
      gstin: _getController('gstin').text.trim(),
      panNumber: _getController('pan').text.trim(),
      description: _getController('description').text.trim(),
    );

    if (!customerForm.isFormValid()) {
      AppSnackBar.show(
        context,
        message: 'Please fill all required fields',
        type: SnackBarType.error,
      );
      return;
    }

    _customerBloc.add(CreateCustomerEvent(customerForm: customerForm));
  }

  @override
  Widget build(BuildContext context) {
    return MultiBlocListener(
      listeners: [
        BlocListener<CreateCustomerBloc, CreateCustomerState>(
          listener: (context, state) {
            if (state is CustomerCreateSuccess) {
              AppSnackBar.show(
                context,
                message: 'Customer created successfully!',
                type: SnackBarType.success,
              );
              Navigator.of(context).pop(true);
            }

            if (state is UpdateCustomerError) {
              AppSnackBar.show(
                context,
                message: state.error,
                type: SnackBarType.error,
              );
            }

            if (state is CustomerCreateFailure) {
              AppSnackBar.show(
                context,
                message: state.error,
                type: SnackBarType.error,
              );
            }

            if (state is GetCustomerLoadState) {
              _initializeControllersFromState(state);
            }

            if (state is UpdateCustomerLoadState) {
              AppSnackBar.show(
                context,
                message: 'Customer updated successfully!',
                type: SnackBarType.success,
              );
              Navigator.of(context).pop(true);
            }
          },
        ),
      ],
      child: Scaffold(
        backgroundColor: const Color(0xFFF8FAFC),
        appBar: CommonAppBar(
          title: widget.edit ? 'Update Customer' : 'Create Customer',
        ),
        bottomNavigationBar: _buildBottomActionBar(context),
        body: Form(
          key: _formKey,
          child: SingleChildScrollView(
            keyboardDismissBehavior: ScrollViewKeyboardDismissBehavior.onDrag,
            padding: const EdgeInsets.fromLTRB(16, 16, 16, 32),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (isEdit == false) _buildReadOnlyBanner(),

                // ── Card 1: Company Details ──
                _buildSectionCard(
                  icon: Icons.business_rounded,
                  title: 'Company Details',
                  subtitle: 'Legal name, industry and commercial profile',
                  children: [
                    AppTextField(
                      showLabel: true,
                      isRequired: true,
                      enabled: isEdit ?? true,
                      labelText: 'Company Name',
                      hint: 'Enter registered company name',
                      keyboardType: TextInputType.name,
                      controller: _getController('companyName'),
                      validator: Validators.validateCompanyName,
                    ),
                    const SizedBox(height: 16),
                    ValueListenableBuilder<String?>(
                      valueListenable: _industryNotifier,
                      builder: (context, industryValue, _) {
                        return _buildIndustryDropdown(industryValue);
                      },
                    ),
                    const SizedBox(height: 16),
                    Row(
                      children: [
                        Expanded(
                          child: AppTextField(
                            showLabel: true,
                            enabled: isEdit ?? true,
                            keyboardType: TextInputType.number,
                            labelText: 'Annual Revenue',
                            hint: '0.00',
                            controller: _getController('revenue'),
                            validator: (value) => value?.isEmpty == true
                                ? null
                                : Validators.validateRevenue(value),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: AppTextField(
                            showLabel: true,
                            enabled: isEdit ?? true,
                            labelText: 'Website',
                            hint: 'www.example.com',
                            keyboardType: TextInputType.url,
                            controller: _getController('website'),
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 16),
                    AppTextField(
                      enabled: isEdit ?? true,
                      showLabel: true,
                      labelText: 'Email Address',
                      keyboardType: TextInputType.emailAddress,
                      hint: 'info@company.com',
                      controller: _getController('email'),
                      validator: (value) => value?.isEmpty == true
                          ? null
                          : Validators.validateEmail(value),
                    ),
                  ],
                ),

                // ── Card 2: Contact Numbers ──
                _buildSectionCard(
                  icon: Icons.phone_rounded,
                  title: 'Contact Information',
                  subtitle: 'Primary and secondary phone lines',
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: AppTextField(
                            enabled: isEdit ?? true,
                            showLabel: true,
                            isRequired: true,
                            keyboardType: TextInputType.phone,
                            labelText: 'Primary Number',
                            hint: 'Enter 10-digit number',
                            isTenDigitPhone: true,
                            controller: _getController('primaryNumber'),
                            validator: Validators.validatePhone,
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: AppTextField(
                            showLabel: true,
                            enabled: isEdit ?? true,
                            keyboardType: TextInputType.phone,
                            labelText: 'Secondary Number',
                            hint: 'Optional phone number',
                            controller: _getController('secondaryNumber'),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),

                // ── Card 3: Address Information ──
                _buildSectionCard(
                  icon: Icons.location_on_rounded,
                  title: 'Billing & Physical Address',
                  subtitle: 'Official registered address for invoicing',
                  children: [
                    AppTextField(
                      showLabel: true,
                      enabled: isEdit ?? true,
                      isRequired: true,
                      labelText: 'Street Address',
                      hint: 'Enter street name, building or suite',
                      keyboardType: TextInputType.streetAddress,
                      controller: _getController('streetAddress'),
                      validator: (value) =>
                          Validators.validateRequired(value, 'Street address'),
                    ),
                    const SizedBox(height: 16),
                    BlocBuilder<CreateLeadBloc, CreateLeadState>(
                      builder: (context, leadState) {
                        return _buildLocationDropdowns(leadState);
                      },
                    ),
                    const SizedBox(height: 16),
                    AppTextField(
                      enabled: isEdit ?? true,
                      showLabel: true,
                      isRequired: true,
                      labelText: 'ZIP / Postal Code',
                      hint: 'Enter ZIP code',
                      keyboardType: TextInputType.number,
                      controller: _getController('zipCode'),
                      validator: (value) =>
                          Validators.validateRequired(value, 'ZIP Code'),
                    ),
                  ],
                ),

                // ── Card 4: Tax & Compliance ──
                _buildSectionCard(
                  icon: Icons.receipt_long_rounded,
                  title: 'Tax & Compliance',
                  subtitle: 'GST and PAN tax identification details',
                  children: [
                    Row(
                      children: [
                        Expanded(
                          child: AppTextField(
                            enabled: isEdit ?? true,
                            showLabel: true,
                            labelText: 'GSTIN',
                            hint: 'Enter 15-digit GSTIN',
                            keyboardType: TextInputType.text,
                            controller: _getController('gstin'),
                            validator: (value) => value?.isEmpty == true
                                ? null
                                : Validators.validateGSTIN(value),
                          ),
                        ),
                        const SizedBox(width: 12),
                        Expanded(
                          child: AppTextField(
                            showLabel: true,
                            enabled: isEdit ?? true,
                            labelText: 'PAN Number',
                            hint: 'Enter 10-digit PAN',
                            keyboardType: TextInputType.text,
                            controller: _getController('pan'),
                            validator: (value) => value?.isEmpty == true
                                ? null
                                : Validators.validatePAN(value),
                          ),
                        ),
                      ],
                    ),
                  ],
                ),

                // ── Card 5: Additional Notes ──
                _buildSectionCard(
                  icon: Icons.description_rounded,
                  title: 'Additional Notes',
                  subtitle: 'Internal remarks or customer background context',
                  children: [
                    AppTextField(
                      showLabel: true,
                      enabled: isEdit ?? true,
                      labelText: 'Description / Notes',
                      hint: 'Enter relevant background notes or commercial context...',
                      maxLines: 4,
                      controller: _getController('description'),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildIndustryDropdown(String? currentSelected) {
    final industries = List<String>.from(CreateLeadConstants.industries);
    if (currentSelected != null &&
        currentSelected.trim().isNotEmpty &&
        !industries.any((i) =>
            i.trim().toLowerCase() == currentSelected.trim().toLowerCase())) {
      industries.add(currentSelected.trim());
    }

    final matching = industries.firstWhere(
      (i) => i.trim().toLowerCase() == (currentSelected ?? '').trim().toLowerCase(),
      orElse: () => '',
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildFieldLabel('Industry', isRequired: true),
        DropdownFlutter<String>(
          key: ValueKey('industry_${matching.isNotEmpty ? matching : 'none'}'),
          enabled: isEdit ?? true,
          initialItem: matching.isNotEmpty ? matching : null,
          decoration: _dropdownDecoration(),
          hintText: 'Select Industry',
          items: industries,
          onChanged: _onIndustryChanged,
        ),
      ],
    );
  }

  Widget _buildLocationDropdowns(CreateLeadState leadState) {
    if (leadState is! CreateLeadDataState) return const SizedBox.shrink();

    return Column(
      children: [
        _buildCountryDropdown(leadState),
        if (leadState.selectedCountry != null) const SizedBox(height: 16),
        if (leadState.selectedCountry != null) _buildStateDropdown(leadState),
        if (leadState.selectedState != null) const SizedBox(height: 16),
        if (leadState.selectedState != null) _buildCityDropdown(leadState),
      ],
    );
  }

  Widget _buildCountryDropdown(CreateLeadDataState state) {
    final matchingCountry = _findMatchingObject(
      state.selectedCountry,
      state.countries,
      (country) => country.name,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildFieldLabel('Country', isRequired: true),
        state.countriesLoading
            ? CreateLeadHelper.buildDropdownLoading()
            : DropdownFlutter<CountryName>.search(
                enabled: isEdit ?? true,
                initialItem: matchingCountry,
                decoration: _dropdownDecoration(),
                hintText: 'Select Country',
                items: state.countries,
                onChanged: _onCountryChanged,
              ),
      ],
    );
  }

  Widget _buildStateDropdown(CreateLeadDataState state) {
    final matchingState = _findMatchingObject(
      state.selectedState,
      state.states,
      (stateObj) => stateObj.name,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildFieldLabel('State', isRequired: true),
        state.statesLoading
            ? CreateLeadHelper.buildDropdownLoading()
            : DropdownFlutter<StateName>.search(
                enabled: isEdit ?? true,
                initialItem: matchingState,
                decoration: _dropdownDecoration(),
                hintText: 'Select State',
                items: state.states,
                onChanged: _onStateChanged,
              ),
      ],
    );
  }

  Widget _buildCityDropdown(CreateLeadDataState state) {
    final matchingCity = _findMatchingObject(
      state.selectedCity,
      state.cities,
      (city) => city.name,
    );

    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        _buildFieldLabel('City', isRequired: true),
        state.citiesLoading
            ? CreateLeadHelper.buildDropdownLoading()
            : DropdownFlutter<CityName>.search(
                enabled: isEdit ?? true,
                initialItem: matchingCity,
                decoration: _dropdownDecoration(),
                hintText: 'Select City',
                items: state.cities,
                onChanged: _onCityChanged,
              ),
      ],
    );
  }

  T? _findMatchingObject<T>(
    T? selected,
    List<T> items,
    String Function(T) getName,
  ) {
    if (selected == null || items.isEmpty) return null;
    final selectedName = getName(selected);
    return items.firstWhere(
      (item) => getName(item) == selectedName,
      orElse: () => items.first,
    );
  }

  Widget _buildBottomActionBar(BuildContext context) {
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 16),
      decoration: BoxDecoration(
        color: Colors.white,
        boxShadow: [
          BoxShadow(
            color: Colors.black.withValues(alpha: 0.05),
            blurRadius: 10,
            offset: const Offset(0, -4),
          ),
        ],
      ),
      child: SafeArea(
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: () => Navigator.pop(context),
                style: OutlinedButton.styleFrom(
                  foregroundColor: const Color(0xFF64748B),
                  side: const BorderSide(color: Color(0xFFCBD5E1)),
                  padding: const EdgeInsets.symmetric(vertical: 14),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: const Text(
                  'Cancel',
                  style: TextStyle(fontWeight: FontWeight.w600),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              flex: 2,
              child: BlocBuilder<CreateCustomerBloc, CreateCustomerState>(
                builder: (context, state) {
                  final isLoading = widget.edit
                      ? state is UpdateCustomerLoadingState
                      : state is CustomerLoading;
                  final canSubmit = isEdit ?? true;

                  return ElevatedButton(
                    onPressed: (!canSubmit || isLoading)
                        ? null
                        : (widget.edit ? _updateCustomer : _onCreateCustomer),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: const Color(0xFF2563EB),
                      disabledBackgroundColor: const Color(0xFF93C5FD),
                      foregroundColor: Colors.white,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 14),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: isLoading
                        ? const SizedBox(
                            height: 20,
                            width: 20,
                            child: CircularProgressIndicator(
                              color: Colors.white,
                              strokeWidth: 2,
                            ),
                          )
                        : Text(
                            widget.edit ? 'Update Customer' : 'Create Customer',
                            style: const TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 14,
                            ),
                          ),
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }
}
