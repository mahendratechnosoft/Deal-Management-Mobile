import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:go_router/go_router.dart';
import 'package:intl/intl.dart';
import 'package:xpertbiz/core/utils/app_colors.dart';
import 'package:xpertbiz/core/utils/responsive.dart';
import 'package:xpertbiz/core/widgtes/app_appbar.dart';
import 'package:xpertbiz/core/widgtes/app_snackbar.dart';
import 'package:xpertbiz/core/widgtes/skeleton_widget.dart';
import 'package:xpertbiz/di/injection_container.dart';
import 'package:xpertbiz/features/app_route_name.dart';
import 'package:xpertbiz/features/auth/data/locale_data/hive_service.dart';
import 'package:xpertbiz/features/daily_timesheet/bloc/daily_timesheet_bloc.dart';
import 'package:xpertbiz/features/daily_timesheet/bloc/daily_timesheet_event.dart';
import 'package:xpertbiz/features/daily_timesheet/bloc/daily_timesheet_state.dart';
import 'package:xpertbiz/features/daily_timesheet/data/models/daily_timesheet_model.dart';
import 'package:xpertbiz/features/daily_timesheet/presentation/widgets/daily_timesheet_detail_sheet.dart';
import 'package:xpertbiz/features/daily_timesheet/presentation/widgets/daily_timesheet_entry_card.dart';
import 'package:xpertbiz/features/daily_timesheet/presentation/widgets/delete_daily_timesheet_dialog.dart';
import 'package:xpertbiz/features/drawer/presentation/custom_drawer.dart';
import 'package:xpertbiz/features/timesheet/data/model/employee_item_model.dart';

class DailyTimesheetScreen extends StatelessWidget {
  const DailyTimesheetScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final user = AuthLocalStorage.getUser();
    final hasViewAll = user?.moduleAccess.dailyTimeSheetViewAll ?? false;

    return BlocProvider(
      create: (_) {
        final bloc = sl<DailyTimesheetBloc>()
          ..add(LoadDailyTimesheetsEvent(weekDate: DateTime.now()));
        if (hasViewAll) {
          bloc.add(const LoadDailyTimesheetEmployeesEvent());
        }
        return bloc;
      },
      child: const _DailyTimesheetView(),
    );
  }
}

class _DailyTimesheetView extends StatefulWidget {
  const _DailyTimesheetView();

  @override
  State<_DailyTimesheetView> createState() => _DailyTimesheetViewState();
}

class _DailyTimesheetViewState extends State<_DailyTimesheetView> {
  final TextEditingController _searchController = TextEditingController();
  Timer? _searchDebounce;

  bool _hasViewAll = false;
  bool _canCreate = false;
  bool _canEdit = false;
  bool _canDelete = false;

  DateTime _currentWeekStart = DailyTimesheetBloc.startOfWeek(DateTime.now());
  DateTime _selectedDay = DateTime(
    DateTime.now().year,
    DateTime.now().month,
    DateTime.now().day,
  );
  String? _selectedEmployeeId;
  String? _selectedEmployeeName;
  List<EmployeeItemModel> _employees = const [];
  bool _employeesLoading = false;

  @override
  void initState() {
    super.initState();
    final access = AuthLocalStorage.getUser()?.moduleAccess;
    _hasViewAll = access?.dailyTimeSheetViewAll ?? false;
    _canCreate = access?.dailyTSheetCreate ?? false;
    _canEdit = access?.dailyTimeSheetEdit ?? false;
    _canDelete = access?.dailyTimeSheetDelete ?? false;
  }

  @override
  void dispose() {
    _searchController.dispose();
    _searchDebounce?.cancel();
    super.dispose();
  }

  bool get _isCurrentWeek {
    final thisWeekStart = DailyTimesheetBloc.startOfWeek(DateTime.now());
    return _currentWeekStart.year == thisWeekStart.year &&
        _currentWeekStart.month == thisWeekStart.month &&
        _currentWeekStart.day == thisWeekStart.day;
  }

  bool _isSameDay(DateTime a, DateTime b) {
    return a.year == b.year && a.month == b.month && a.day == b.day;
  }

  void _changeWeek(DateTime anyDateInWeek, {DateTime? selectDay}) {
    final normalized =
        DateTime(anyDateInWeek.year, anyDateInWeek.month, anyDateInWeek.day);
    final start = DailyTimesheetBloc.startOfWeek(normalized);
    final thisWeekStart = DailyTimesheetBloc.startOfWeek(DateTime.now());
    final isNowWeek = _isSameDay(start, thisWeekStart);
    final now = DateTime.now();

    final nextSelected = selectDay != null
        ? DateTime(selectDay.year, selectDay.month, selectDay.day)
        : (isNowWeek ? DateTime(now.year, now.month, now.day) : start);

    setState(() {
      _currentWeekStart = start;
      _selectedDay = nextSelected;
    });
    context.read<DailyTimesheetBloc>().add(
          LoadDailyTimesheetsEvent(weekDate: start),
        );
  }

  Future<void> _pickWeek() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDay,
      firstDate: DateTime(2020),
      lastDate: DateTime(2035),
      builder: (context, child) => Theme(
        data: Theme.of(context).copyWith(
          colorScheme: const ColorScheme.light(
            primary: AppColors.primary,
            onPrimary: Colors.white,
            onSurface: Color(0xFF0F172A),
          ),
        ),
        child: child!,
      ),
    );
    if (picked != null && mounted) {
      final newWeekStart = DailyTimesheetBloc.startOfWeek(picked);
      if (_isSameDay(newWeekStart, _currentWeekStart)) {
        setState(() {
          _selectedDay = DateTime(picked.year, picked.month, picked.day);
        });
      } else {
        _changeWeek(picked, selectDay: picked);
      }
    }
  }

  void _onSearchChanged(String query) {
    setState(() {}); // refresh clear icon visibility
    _searchDebounce?.cancel();
    _searchDebounce = Timer(const Duration(milliseconds: 350), () {
      if (!mounted) return;
      context.read<DailyTimesheetBloc>().add(
            LoadDailyTimesheetsEvent(search: query.trim()),
          );
    });
  }

  void _onEmployeeSelected(EmployeeItemModel? employee) {
    setState(() {
      _selectedEmployeeId = employee?.employeeId;
      _selectedEmployeeName = employee?.name;
    });
    context.read<DailyTimesheetBloc>().add(
          LoadDailyTimesheetsEvent(
            employeeId: employee?.employeeId,
            clearEmployeeFilter: employee == null,
          ),
        );
  }

  Future<void> _openCreateOrEditForm({
    DailyTimesheetModel? editingEntry,
    DateTime? initialDate,
  }) async {
    final bloc = context.read<DailyTimesheetBloc>();
    final result = await context.push(
      AppRouteName.createDailyTimesheet,
      extra: editingEntry ?? initialDate,
    );
    if (result == true && mounted) {
      bloc.add(const LoadDailyTimesheetsEvent(isRefresh: true));
    }
  }

  void _confirmDelete(DailyTimesheetModel entry) {
    String label = entry.date;
    try {
      label = DateFormat('dd MMM yyyy').format(DateTime.parse(entry.date));
    } catch (_) {}

    showDeleteDailyTimesheetDialog(
      context,
      dateLabel: label,
      onConfirm: () {
        context
            .read<DailyTimesheetBloc>()
            .add(DeleteDailyTimesheetEvent(entry.dailyTimesheetId));
      },
    );
  }

  void _openDetailSheet(DailyTimesheetModel entry) {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => DailyTimesheetDetailSheet(
        entry: entry,
        canEdit: _canEdit,
        canDelete: _canDelete,
        onEdit: () => _openCreateOrEditForm(editingEntry: entry),
        onDelete: () => _confirmDelete(entry),
      ),
    );
  }

  Future<void> _showEmployeePickerSheet() async {
    if (_employeesLoading) return;
    final selected = await showModalBottomSheet<EmployeeItemModel?>(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => _EmployeePickerSheet(
        employees: _employees,
        selectedEmployeeId: _selectedEmployeeId,
      ),
    );
    // Sentinel handling: null means dismissed; empty employeeId means "All Employees"
    if (selected == null || !mounted) return;
    if (selected.employeeId.isEmpty) {
      _onEmployeeSelected(null);
    } else {
      _onEmployeeSelected(selected);
    }
  }

  String _formatWeekRange(DateTime start, DateTime end) {
    if (start.year == end.year && start.month == end.month) {
      return '${DateFormat('dd').format(start)} – ${DateFormat('dd MMM yyyy').format(end)}';
    }
    if (start.year == end.year) {
      return '${DateFormat('dd MMM').format(start)} – ${DateFormat('dd MMM yyyy').format(end)}';
    }
    return '${DateFormat('dd MMM yyyy').format(start)} – ${DateFormat('dd MMM yyyy').format(end)}';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      drawer: const CustomDrawer(),
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: CommonAppBar(
        title: 'Daily Timesheet',
        actions: [
          if (_canCreate)
            Padding(
              padding: EdgeInsets.symmetric(
                vertical: Responsive.h(8.5),
                horizontal: Responsive.h(6),
              ),
              child: ElevatedButton.icon(
                onPressed: () => _openCreateOrEditForm(
                  initialDate: _selectedDay,
                ),
                icon: Icon(
                  Icons.add_rounded,
                  size: Responsive.h(16),
                  color: AppColors.primary,
                ),
                label: Text(
                  'Add',
                  style: TextStyle(
                    fontSize: Responsive.h(12),
                    fontWeight: FontWeight.w700,
                    color: AppColors.primary,
                  ),
                ),
                style: ElevatedButton.styleFrom(
                  backgroundColor: Colors.white,
                  elevation: 0,
                  padding: EdgeInsets.symmetric(horizontal: Responsive.h(10)),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(Responsive.h(8)),
                  ),
                ),
              ),
            ),
        ],
      ),
      body: BlocConsumer<DailyTimesheetBloc, DailyTimesheetState>(
        listener: (context, state) {
          if (state is DailyTimesheetLoaded) {
            _currentWeekStart = state.weekStart;
            _employees = state.employees;
            _employeesLoading = state.employeesLoading;
            if (state.actionMessage != null) {
              AppSnackBar.show(
                context,
                message: state.actionMessage!,
                type: state.isActionSuccess
                    ? SnackBarType.success
                    : SnackBarType.error,
              );
            }
          } else if (state is DailyTimesheetLoading) {
            _currentWeekStart = state.weekStart;
            _employees = state.employees;
          } else if (state is DailyTimesheetError) {
            _currentWeekStart = state.weekStart;
            _employees = state.employees;
          }
        },
        builder: (context, state) {
          final weekEnd = DateTime(
            _currentWeekStart.year,
            _currentWeekStart.month,
            _currentWeekStart.day + 6,
          );
          final weekDays = List.generate(
            7,
            (index) => DateTime(
              _currentWeekStart.year,
              _currentWeekStart.month,
              _currentWeekStart.day + index,
            ),
          );
          final grouped = state is DailyTimesheetLoaded
              ? state.groupedByDate
              : const <String, List<DailyTimesheetModel>>{};

          return Column(
            children: [
              // 1. Weekly Date Range Selector + 7-Day Row Strip
              _buildWeekHeader(
                weekStart: _currentWeekStart,
                weekEnd: weekEnd,
                weekDays: weekDays,
                grouped: grouped,
              ),

              // 2. Search + Employee Dropdown Filter (for getAll access)
              _buildFilterBar(),

              // 3. Selected Day Timesheets List
              Expanded(
                child: _buildBody(state),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _buildWeekHeader({
    required DateTime weekStart,
    required DateTime weekEnd,
    required List<DateTime> weekDays,
    required Map<String, List<DailyTimesheetModel>> grouped,
  }) {
    final now = DateTime.now();

    return Container(
      padding: EdgeInsets.fromLTRB(
        Responsive.h(12),
        Responsive.h(9),
        Responsive.h(12),
        Responsive.h(8),
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          bottom: BorderSide(color: Color(0xFFE2E8F0), width: 0.8),
        ),
      ),
      child: Column(
        children: [
          Row(
            children: [
              // Previous Week
              _buildNavArrow(
                icon: Icons.chevron_left_rounded,
                tooltip: 'Previous Week',
                onTap: () => _changeWeek(
                  weekStart.subtract(const Duration(days: 7)),
                ),
              ),
              SizedBox(width: Responsive.h(8)),

              // Tappable Week Range Pill
              Expanded(
                child: InkWell(
                  onTap: _pickWeek,
                  borderRadius: BorderRadius.circular(Responsive.h(10)),
                  child: Container(
                    padding: EdgeInsets.symmetric(
                      horizontal: Responsive.h(12),
                      vertical: Responsive.h(8),
                    ),
                    decoration: BoxDecoration(
                      color: const Color(0xFFEFF6FF),
                      borderRadius: BorderRadius.circular(Responsive.h(10)),
                      border: Border.all(
                        color: const Color(0xFFBFDBFE),
                        width: 0.9,
                      ),
                    ),
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Icon(
                          Icons.calendar_today_rounded,
                          size: Responsive.h(14),
                          color: const Color(0xFF1D4ED8),
                        ),
                        SizedBox(width: Responsive.h(7)),
                        Flexible(
                          child: Text(
                            _formatWeekRange(weekStart, weekEnd),
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: TextStyle(
                              fontSize: Responsive.h(12.5),
                              fontWeight: FontWeight.w700,
                              color: const Color(0xFF1E3A8A),
                            ),
                          ),
                        ),
                        SizedBox(width: Responsive.h(4)),
                        Icon(
                          Icons.keyboard_arrow_down_rounded,
                          size: Responsive.h(16),
                          color: const Color(0xFF1D4ED8),
                        ),
                      ],
                    ),
                  ),
                ),
              ),

              if (!_isCurrentWeek) ...[
                SizedBox(width: Responsive.h(6)),
                InkWell(
                  onTap: () => _changeWeek(DateTime.now()),
                  borderRadius: BorderRadius.circular(Responsive.h(8)),
                  child: Container(
                    height: Responsive.h(36),
                    padding: EdgeInsets.symmetric(horizontal: Responsive.h(9)),
                    decoration: BoxDecoration(
                      color: const Color(0xFFDBEAFE),
                      borderRadius: BorderRadius.circular(Responsive.h(8)),
                    ),
                    child: Center(
                      child: Text(
                        'Today',
                        style: TextStyle(
                          fontSize: Responsive.h(11),
                          fontWeight: FontWeight.w700,
                          color: const Color(0xFF1D4ED8),
                        ),
                      ),
                    ),
                  ),
                ),
              ],

              SizedBox(width: Responsive.h(8)),

              // Next Week
              _buildNavArrow(
                icon: Icons.chevron_right_rounded,
                tooltip: 'Next Week',
                onTap: () => _changeWeek(
                  weekStart.add(const Duration(days: 7)),
                ),
              ),
            ],
          ),

          SizedBox(height: Responsive.h(8)),

          // 7 Week Days Top Row
          Row(
            children: List.generate(weekDays.length, (index) {
              final day = weekDays[index];
              final isSelected = _isSameDay(day, _selectedDay);
              final isToday = _isSameDay(day, now);
              final dateKey = DateFormat('yyyy-MM-dd').format(day);
              final hasEntries = grouped[dateKey]?.isNotEmpty ?? false;

              final bgColor = isSelected
                  ? AppColors.primary
                  : isToday
                      ? const Color(0xFFEFF6FF)
                      : hasEntries
                          ? const Color(0xFFF0FDF4)
                          : const Color(0xFFF8FAFC);
              final borderColor = isSelected
                  ? AppColors.primary
                  : isToday
                      ? const Color(0xFF93C5FD)
                      : hasEntries
                          ? const Color(0xFFBBF7D0)
                          : const Color(0xFFE2E8F0);
              final dayLabelColor = isSelected
                  ? Colors.white.withValues(alpha: 0.88)
                  : isToday
                      ? const Color(0xFF1D4ED8)
                      : hasEntries
                          ? const Color(0xFF15803D)
                          : const Color(0xFF64748B);
              final dayNumColor = isSelected
                  ? Colors.white
                  : isToday
                      ? const Color(0xFF1E3A8A)
                      : hasEntries
                          ? const Color(0xFF166534)
                          : const Color(0xFF0F172A);

              return Expanded(
                child: Padding(
                  padding: EdgeInsets.symmetric(horizontal: Responsive.h(2.5)),
                  child: InkWell(
                    onTap: () {
                      setState(() => _selectedDay = day);
                    },
                    borderRadius: BorderRadius.circular(Responsive.h(9)),
                    child: AnimatedContainer(
                      duration: const Duration(milliseconds: 160),
                      padding: EdgeInsets.symmetric(
                        vertical: Responsive.h(6),
                      ),
                      decoration: BoxDecoration(
                        color: bgColor,
                        borderRadius: BorderRadius.circular(Responsive.h(9)),
                        border: Border.all(
                          color: borderColor,
                          width: isSelected || isToday ? 1.2 : 0.8,
                        ),
                      ),
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Text(
                            DateFormat('EEE').format(day).toUpperCase(),
                            style: TextStyle(
                              fontSize: Responsive.h(9),
                              fontWeight: FontWeight.w700,
                              color: dayLabelColor,
                              letterSpacing: 0.3,
                            ),
                          ),
                          SizedBox(height: Responsive.h(2)),
                          Text(
                            DateFormat('dd').format(day),
                            style: TextStyle(
                              fontSize: Responsive.h(14),
                              fontWeight: FontWeight.w800,
                              color: dayNumColor,
                              height: 1.05,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
              );
            }),
          ),
        ],
      ),
    );
  }

  Widget _buildNavArrow({
    required IconData icon,
    required String tooltip,
    required VoidCallback onTap,
  }) {
    return Tooltip(
      message: tooltip,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(Responsive.h(9)),
        child: Container(
          height: Responsive.h(36),
          width: Responsive.h(36),
          decoration: BoxDecoration(
            color: const Color(0xFFF1F5F9),
            borderRadius: BorderRadius.circular(Responsive.h(9)),
            border: Border.all(color: const Color(0xFFE2E8F0), width: 0.8),
          ),
          child: Icon(
            icon,
            size: Responsive.h(20),
            color: const Color(0xFF334155),
          ),
        ),
      ),
    );
  }

  Widget _buildFilterBar() {
    final hasEmployeeFilter = _selectedEmployeeId != null;

    return Container(
      padding: EdgeInsets.fromLTRB(
        Responsive.h(14),
        Responsive.h(8),
        Responsive.h(14),
        Responsive.h(8),
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        border: Border(
          bottom: BorderSide(color: Color(0xFFE2E8F0), width: 0.8),
        ),
      ),
      child: Column(
        children: [
          // Search Bar
          SizedBox(
            height: Responsive.h(38),
            child: TextField(
              controller: _searchController,
              onChanged: _onSearchChanged,
              style: TextStyle(
                fontSize: Responsive.h(12.5),
                color: const Color(0xFF0F172A),
              ),
              decoration: InputDecoration(
                hintText: 'Search work description or employee...',
                hintStyle: TextStyle(
                  fontSize: Responsive.h(12),
                  color: const Color(0xFF94A3B8),
                ),
                prefixIcon: Icon(
                  Icons.search_rounded,
                  size: Responsive.h(17),
                  color: const Color(0xFF64748B),
                ),
                suffixIcon: _searchController.text.isNotEmpty
                    ? IconButton(
                        icon: const Icon(Icons.clear_rounded, size: 16),
                        onPressed: () {
                          _searchController.clear();
                          _onSearchChanged('');
                        },
                      )
                    : null,
                filled: true,
                fillColor: const Color(0xFFF1F5F9),
                contentPadding: EdgeInsets.zero,
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(Responsive.h(8)),
                  borderSide: BorderSide.none,
                ),
              ),
            ),
          ),

          // Employee Dropdown Filter (ONLY for users with dailyTimeSheetViewAll access)
          if (_hasViewAll) ...[
            SizedBox(height: Responsive.h(8)),
            InkWell(
              onTap: _showEmployeePickerSheet,
              borderRadius: BorderRadius.circular(Responsive.h(8)),
              child: Container(
                height: Responsive.h(38),
                padding: EdgeInsets.symmetric(horizontal: Responsive.h(11)),
                decoration: BoxDecoration(
                  color: hasEmployeeFilter
                      ? const Color(0xFFEFF6FF)
                      : const Color(0xFFF8FAFC),
                  borderRadius: BorderRadius.circular(Responsive.h(8)),
                  border: Border.all(
                    color: hasEmployeeFilter
                        ? const Color(0xFF93C5FD)
                        : const Color(0xFFE2E8F0),
                    width: 0.9,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.person_outline_rounded,
                      size: Responsive.h(17),
                      color: hasEmployeeFilter
                          ? const Color(0xFF1D4ED8)
                          : const Color(0xFF64748B),
                    ),
                    SizedBox(width: Responsive.h(8)),
                    Expanded(
                      child: Text(
                        _selectedEmployeeName ?? 'All Employees',
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: TextStyle(
                          fontSize: Responsive.h(12.5),
                          fontWeight: hasEmployeeFilter
                              ? FontWeight.w700
                              : FontWeight.w500,
                          color: hasEmployeeFilter
                              ? const Color(0xFF1D4ED8)
                              : const Color(0xFF334155),
                        ),
                      ),
                    ),
                    if (_employeesLoading)
                      SizedBox(
                        width: Responsive.h(14),
                        height: Responsive.h(14),
                        child: const CircularProgressIndicator(strokeWidth: 2),
                      )
                    else if (hasEmployeeFilter)
                      GestureDetector(
                        onTap: () => _onEmployeeSelected(null),
                        child: Padding(
                          padding: EdgeInsets.all(Responsive.h(2)),
                          child: Icon(
                            Icons.close_rounded,
                            size: Responsive.h(16),
                            color: const Color(0xFF1D4ED8),
                          ),
                        ),
                      )
                    else
                      Icon(
                        Icons.keyboard_arrow_down_rounded,
                        size: Responsive.h(19),
                        color: const Color(0xFF64748B),
                      ),
                  ],
                ),
              ),
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildBody(DailyTimesheetState state) {
    if (state is DailyTimesheetLoading || state is DailyTimesheetInitial) {
      return const SkeletonCard(isLoading: true, itemCount: 5);
    }

    if (state is DailyTimesheetError) {
      return _buildErrorState(state.message);
    }

    if (state is DailyTimesheetLoaded) {
      final dateKey = DateFormat('yyyy-MM-dd').format(_selectedDay);
      final dayEntries = state.groupedByDate[dateKey] ?? const [];
      final selectedDateLabel =
          DateFormat('EEEE, dd MMM yyyy').format(_selectedDay);
      final isToday = _isSameDay(_selectedDay, DateTime.now());

      return RefreshIndicator(
        onRefresh: () async {
          final bloc = context.read<DailyTimesheetBloc>();
          bloc.add(const LoadDailyTimesheetsEvent(isRefresh: true));
          await Future.delayed(const Duration(milliseconds: 350));
        },
        child: CustomScrollView(
          physics: const AlwaysScrollableScrollPhysics(),
          slivers: [
            // Selected Day Header
            SliverToBoxAdapter(
              child: Padding(
                padding: EdgeInsets.fromLTRB(
                  Responsive.h(14),
                  Responsive.h(12),
                  Responsive.h(14),
                  Responsive.h(8),
                ),
                child: Row(
                  children: [
                    Text(
                      selectedDateLabel,
                      style: TextStyle(
                        fontSize: Responsive.h(13.5),
                        fontWeight: FontWeight.w700,
                        color: const Color(0xFF0F172A),
                      ),
                    ),
                    if (isToday) ...[
                      SizedBox(width: Responsive.h(6)),
                      Container(
                        padding: EdgeInsets.symmetric(
                          horizontal: Responsive.h(6),
                          vertical: Responsive.h(1.5),
                        ),
                        decoration: BoxDecoration(
                          color: const Color(0xFFDBEAFE),
                          borderRadius: BorderRadius.circular(Responsive.h(4)),
                        ),
                        child: Text(
                          'TODAY',
                          style: TextStyle(
                            fontSize: Responsive.h(9),
                            fontWeight: FontWeight.w800,
                            color: const Color(0xFF1D4ED8),
                            letterSpacing: 0.4,
                          ),
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),

            if (dayEntries.isEmpty)
              SliverFillRemaining(
                hasScrollBody: false,
                child: _buildEmptyDayState(selectedDateLabel),
              )
            else
              SliverPadding(
                padding: EdgeInsets.fromLTRB(
                  Responsive.h(12),
                  Responsive.h(2),
                  Responsive.h(12),
                  Responsive.h(24),
                ),
                sliver: SliverList.separated(
                  itemCount: dayEntries.length,
                  separatorBuilder: (_, __) =>
                      SizedBox(height: Responsive.h(10)),
                  itemBuilder: (context, index) {
                    final entry = dayEntries[index];
                    return Container(
                      decoration: BoxDecoration(
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(Responsive.h(12)),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.03),
                            blurRadius: 6,
                            offset: const Offset(0, 2),
                          ),
                        ],
                      ),
                      child: DailyTimesheetEntryCard(
                        entry: entry,
                        canEdit: _canEdit,
                        canDelete: _canDelete,
                        onTap: () => _openDetailSheet(entry),
                        onEdit: () => _openCreateOrEditForm(editingEntry: entry),
                        onDelete: () => _confirmDelete(entry),
                      ),
                    );
                  },
                ),
              ),
          ],
        ),
      );
    }

    return const SizedBox.shrink();
  }

  Widget _buildEmptyDayState(String dateLabel) {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(Responsive.h(28)),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Container(
              padding: EdgeInsets.all(Responsive.h(16)),
              decoration: const BoxDecoration(
                color: Color(0xFFEFF6FF),
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.event_note_outlined,
                size: Responsive.h(40),
                color: const Color(0xFF3B82F6),
              ),
            ),
            SizedBox(height: Responsive.h(14)),
            Text(
              'No Timesheets Found',
              style: TextStyle(
                fontSize: Responsive.h(15),
                fontWeight: FontWeight.w700,
                color: const Color(0xFF1E293B),
              ),
            ),
            SizedBox(height: Responsive.h(4)),
            Text(
              'No daily timesheet recorded for $dateLabel.',
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: Responsive.h(12),
                color: const Color(0xFF64748B),
              ),
            ),
            if (_canCreate) ...[
              SizedBox(height: Responsive.h(16)),
              ElevatedButton.icon(
                onPressed: () =>
                    _openCreateOrEditForm(initialDate: _selectedDay),
                icon: const Icon(Icons.add_rounded, size: 17),
                label: const Text('Add Timesheet'),
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppColors.primary,
                  foregroundColor: Colors.white,
                  elevation: 0,
                  padding: EdgeInsets.symmetric(
                    horizontal: Responsive.h(16),
                    vertical: Responsive.h(10),
                  ),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(Responsive.h(9)),
                  ),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildErrorState(String message) {
    return Center(
      child: Padding(
        padding: EdgeInsets.all(Responsive.h(24)),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(
              Icons.error_outline_rounded,
              size: Responsive.h(44),
              color: AppColors.error,
            ),
            SizedBox(height: Responsive.h(10)),
            Text(
              'Failed to Load Timesheets',
              style: TextStyle(
                fontSize: Responsive.h(15),
                fontWeight: FontWeight.w700,
                color: const Color(0xFF1E293B),
              ),
            ),
            SizedBox(height: Responsive.h(4)),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(
                fontSize: Responsive.h(12),
                color: const Color(0xFF64748B),
              ),
            ),
            SizedBox(height: Responsive.h(16)),
            OutlinedButton.icon(
              onPressed: () {
                context.read<DailyTimesheetBloc>().add(
                      LoadDailyTimesheetsEvent(weekDate: _currentWeekStart),
                    );
              },
              icon: const Icon(Icons.refresh_rounded, size: 17),
              label: const Text('Retry'),
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.primary,
                side: const BorderSide(color: Color(0xFFBFDBFE)),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _EmployeePickerSheet extends StatefulWidget {
  final List<EmployeeItemModel> employees;
  final String? selectedEmployeeId;

  const _EmployeePickerSheet({
    required this.employees,
    this.selectedEmployeeId,
  });

  @override
  State<_EmployeePickerSheet> createState() => _EmployeePickerSheetState();
}

class _EmployeePickerSheetState extends State<_EmployeePickerSheet> {
  final TextEditingController _queryController = TextEditingController();
  String _query = '';

  @override
  void dispose() {
    _queryController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final filtered = widget.employees.where((e) {
      if (_query.isEmpty) return true;
      return e.name.toLowerCase().contains(_query.toLowerCase());
    }).toList();

    return Container(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.72,
      ),
      decoration: const BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            margin: EdgeInsets.only(
              top: Responsive.h(10),
              bottom: Responsive.h(8),
            ),
            width: Responsive.h(38),
            height: Responsive.h(4),
            decoration: BoxDecoration(
              color: const Color(0xFFCBD5E1),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          Padding(
            padding: EdgeInsets.symmetric(
              horizontal: Responsive.h(16),
              vertical: Responsive.h(4),
            ),
            child: Row(
              children: [
                Text(
                  'Filter by Employee',
                  style: TextStyle(
                    fontSize: Responsive.h(16),
                    fontWeight: FontWeight.w700,
                    color: const Color(0xFF0F172A),
                  ),
                ),
                const Spacer(),
                IconButton(
                  onPressed: () => Navigator.pop(context),
                  icon: const Icon(Icons.close_rounded, color: Color(0xFF64748B)),
                ),
              ],
            ),
          ),
          Padding(
            padding: EdgeInsets.fromLTRB(
              Responsive.h(16),
              0,
              Responsive.h(16),
              Responsive.h(10),
            ),
            child: SizedBox(
              height: Responsive.h(38),
              child: TextField(
                controller: _queryController,
                onChanged: (v) => setState(() => _query = v.trim()),
                style: TextStyle(fontSize: Responsive.h(12.5)),
                decoration: InputDecoration(
                  hintText: 'Search employee name...',
                  hintStyle: TextStyle(
                    fontSize: Responsive.h(12),
                    color: const Color(0xFF94A3B8),
                  ),
                  prefixIcon: Icon(
                    Icons.search_rounded,
                    size: Responsive.h(17),
                    color: const Color(0xFF64748B),
                  ),
                  filled: true,
                  fillColor: const Color(0xFFF1F5F9),
                  contentPadding: EdgeInsets.zero,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(Responsive.h(8)),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ),
          ),
          const Divider(height: 1, color: Color(0xFFE2E8F0)),
          Flexible(
            child: ListView(
              shrinkWrap: true,
              padding: EdgeInsets.symmetric(vertical: Responsive.h(4)),
              children: [
                // "All Employees" option
                _buildTile(
                  name: 'All Employees',
                  isSelected: widget.selectedEmployeeId == null,
                  icon: Icons.groups_rounded,
                  onTap: () => Navigator.pop(
                    context,
                    EmployeeItemModel(employeeId: '', name: 'All Employees'),
                  ),
                ),
                const Divider(height: 1, color: Color(0xFFF1F5F9)),
                if (filtered.isEmpty)
                  Padding(
                    padding: EdgeInsets.all(Responsive.h(24)),
                    child: Center(
                      child: Text(
                        'No employees found',
                        style: TextStyle(
                          fontSize: Responsive.h(12.5),
                          color: const Color(0xFF64748B),
                        ),
                      ),
                    ),
                  )
                else
                  for (final emp in filtered)
                    _buildTile(
                      name: emp.name,
                      isSelected: widget.selectedEmployeeId == emp.employeeId,
                      onTap: () => Navigator.pop(context, emp),
                    ),
              ],
            ),
          ),
          SafeArea(top: false, child: SizedBox(height: Responsive.h(6))),
        ],
      ),
    );
  }

  Widget _buildTile({
    required String name,
    required bool isSelected,
    IconData? icon,
    required VoidCallback onTap,
  }) {
    return ListTile(
      dense: true,
      onTap: onTap,
      leading: CircleAvatar(
        radius: Responsive.h(15),
        backgroundColor:
            isSelected ? const Color(0xFF2563EB) : const Color(0xFFF1F5F9),
        child: icon != null
            ? Icon(
                icon,
                size: Responsive.h(16),
                color: isSelected ? Colors.white : const Color(0xFF64748B),
              )
            : Text(
                name.isNotEmpty ? name[0].toUpperCase() : '?',
                style: TextStyle(
                  fontSize: Responsive.h(12),
                  fontWeight: FontWeight.w700,
                  color: isSelected ? Colors.white : const Color(0xFF475569),
                ),
              ),
      ),
      title: Text(
        name,
        style: TextStyle(
          fontSize: Responsive.h(13),
          fontWeight: isSelected ? FontWeight.w700 : FontWeight.w500,
          color:
              isSelected ? const Color(0xFF1D4ED8) : const Color(0xFF1E293B),
        ),
      ),
      trailing: isSelected
          ? Icon(
              Icons.check_circle_rounded,
              size: Responsive.h(18),
              color: const Color(0xFF2563EB),
            )
          : null,
    );
  }
}
