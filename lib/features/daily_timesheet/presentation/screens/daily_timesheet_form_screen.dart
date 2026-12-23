import 'dart:io';
import 'package:file_picker/file_picker.dart';
import 'package:flutter/material.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:image_picker/image_picker.dart';
import 'package:intl/intl.dart';
import 'package:xpertbiz/core/utils/app_colors.dart';
import 'package:xpertbiz/core/utils/responsive.dart';
import 'package:xpertbiz/core/widgtes/app_appbar.dart';
import 'package:xpertbiz/core/widgtes/app_snackbar.dart';
import 'package:xpertbiz/di/injection_container.dart';
import 'package:xpertbiz/features/daily_timesheet/bloc/daily_timesheet_bloc.dart';
import 'package:xpertbiz/features/daily_timesheet/bloc/daily_timesheet_event.dart';
import 'package:xpertbiz/features/daily_timesheet/bloc/daily_timesheet_state.dart';
import 'package:xpertbiz/features/daily_timesheet/data/models/daily_timesheet_model.dart';
import 'package:xpertbiz/features/timesheet/checInUser_bloc/bloc.dart';
import 'package:xpertbiz/features/timesheet/checInUser_bloc/event.dart';
import 'package:xpertbiz/features/timesheet/checInUser_bloc/state.dart';

class DailyTimesheetFormArgs {
  final DailyTimesheetModel? editingEntry;
  final DateTime? initialDate;
  final bool checkoutOnSubmit;

  const DailyTimesheetFormArgs({
    this.editingEntry,
    this.initialDate,
    this.checkoutOnSubmit = false,
  });
}

class DailyTimesheetFormScreen extends StatelessWidget {
  final DailyTimesheetModel? editingEntry;
  final DateTime? initialDate;
  final bool checkoutOnSubmit;

  const DailyTimesheetFormScreen({
    super.key,
    this.editingEntry,
    this.initialDate,
    this.checkoutOnSubmit = false,
  });

  @override
  Widget build(BuildContext context) {
    return BlocProvider(
      create: (_) => sl<DailyTimesheetBloc>(),
      child: _DailyTimesheetFormView(
        editingEntry: editingEntry,
        initialDate: initialDate,
        checkoutOnSubmit: checkoutOnSubmit,
      ),
    );
  }
}

class _DailyTimesheetFormView extends StatefulWidget {
  final DailyTimesheetModel? editingEntry;
  final DateTime? initialDate;
  final bool checkoutOnSubmit;

  const _DailyTimesheetFormView({
    this.editingEntry,
    this.initialDate,
    this.checkoutOnSubmit = false,
  });

  @override
  State<_DailyTimesheetFormView> createState() =>
      _DailyTimesheetFormViewState();
}

class _DailyTimesheetFormViewState extends State<_DailyTimesheetFormView> {
  final _formKey = GlobalKey<FormState>();
  final TextEditingController _descriptionController = TextEditingController();
  final ImagePicker _imagePicker = ImagePicker();

  late DateTime _selectedDate;
  final List<String> _existingAttachments = [];
  final List<LocalAttachmentFile> _newFiles = [];

  bool _isCheckingOut = false;

  bool get _isEdit => widget.editingEntry != null;
  bool get _isCheckoutFlow => widget.checkoutOnSubmit && !_isEdit;

  @override
  void initState() {
    super.initState();
    final entry = widget.editingEntry;
    if (entry != null) {
      try {
        _selectedDate = DateTime.parse(entry.date);
      } catch (_) {
        _selectedDate = DateTime.now();
      }
      _descriptionController.text = entry.plainDescription;
      _existingAttachments.addAll(entry.attachments);
    } else {
      _selectedDate = widget.initialDate ?? DateTime.now();
    }
  }

  @override
  void dispose() {
    _descriptionController.dispose();
    super.dispose();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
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
    if (picked != null) {
      setState(() => _selectedDate = picked);
    }
  }

  void _showAttachmentOptions() {
    showModalBottomSheet(
      context: context,
      backgroundColor: Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(Responsive.h(18)),
        ),
      ),
      builder: (sheetCtx) => SafeArea(
        child: Padding(
          padding: EdgeInsets.symmetric(vertical: Responsive.h(10)),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: Responsive.h(38),
                height: Responsive.h(4),
                margin: EdgeInsets.only(bottom: Responsive.h(10)),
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
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    'Add Attachment',
                    style: TextStyle(
                      fontSize: Responsive.h(15),
                      fontWeight: FontWeight.w700,
                      color: const Color(0xFF0F172A),
                    ),
                  ),
                ),
              ),
              ListTile(
                leading: _sheetIcon(
                  Icons.camera_alt_rounded,
                  const Color(0xFF2563EB),
                  const Color(0xFFEFF6FF),
                ),
                title: const Text('Take Photo'),
                subtitle: const Text('Capture using camera'),
                onTap: () {
                  Navigator.pop(sheetCtx);
                  _pickFromCamera();
                },
              ),
              ListTile(
                leading: _sheetIcon(
                  Icons.photo_library_rounded,
                  const Color(0xFF0D9488),
                  const Color(0xFFCCFBF1),
                ),
                title: const Text('Choose Images'),
                subtitle: const Text('Select one or more photos from gallery'),
                onTap: () {
                  Navigator.pop(sheetCtx);
                  _pickFromGallery();
                },
              ),
              ListTile(
                leading: _sheetIcon(
                  Icons.insert_drive_file_rounded,
                  const Color(0xFFD97706),
                  const Color(0xFFFEF3C7),
                ),
                title: const Text('Pick Document'),
                subtitle: const Text('PDF, DOC, DOCX, XLS, JPG, PNG'),
                onTap: () {
                  Navigator.pop(sheetCtx);
                  _pickFiles();
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Widget _sheetIcon(IconData icon, Color fg, Color bg) {
    return Container(
      padding: EdgeInsets.all(Responsive.h(8)),
      decoration: BoxDecoration(
        color: bg,
        borderRadius: BorderRadius.circular(Responsive.h(9)),
      ),
      child: Icon(icon, color: fg, size: Responsive.h(20)),
    );
  }

  Future<void> _pickFromCamera() async {
    try {
      final photo = await _imagePicker.pickImage(
        source: ImageSource.camera,
        imageQuality: 85,
      );
      if (photo == null) return;
      final size = await File(photo.path).length();
      setState(() {
        _newFiles.add(LocalAttachmentFile(
          path: photo.path,
          name: photo.name,
          sizeBytes: size,
        ));
      });
    } catch (e) {
      if (!mounted) return;
      AppSnackBar.show(
        context,
        message: 'Could not open camera.',
        type: SnackBarType.error,
      );
    }
  }

  Future<void> _pickFromGallery() async {
    try {
      final images = await _imagePicker.pickMultiImage(imageQuality: 85);
      if (images.isEmpty) return;
      final additions = <LocalAttachmentFile>[];
      for (final img in images) {
        final size = await File(img.path).length();
        additions.add(LocalAttachmentFile(
          path: img.path,
          name: img.name,
          sizeBytes: size,
        ));
      }
      setState(() => _newFiles.addAll(additions));
    } catch (e) {
      if (!mounted) return;
      AppSnackBar.show(
        context,
        message: 'Could not open gallery.',
        type: SnackBarType.error,
      );
    }
  }

  Future<void> _pickFiles() async {
    try {
      final result = await FilePicker.platform.pickFiles(
        allowMultiple: true,
        type: FileType.custom,
        allowedExtensions: [
          'jpg',
          'jpeg',
          'png',
          'webp',
          'pdf',
          'doc',
          'docx',
          'xls',
          'xlsx',
          'txt',
        ],
      );
      if (result == null || result.files.isEmpty) return;
      setState(() {
        for (final file in result.files) {
          if (file.path != null && file.path!.isNotEmpty) {
            _newFiles.add(LocalAttachmentFile(
              path: file.path!,
              name: file.name,
              sizeBytes: file.size,
            ));
          }
        }
      });
    } catch (e) {
      if (!mounted) return;
      AppSnackBar.show(
        context,
        message: 'Could not pick file.',
        type: SnackBarType.error,
      );
    }
  }

  void _submit() {
    FocusScope.of(context).unfocus();
    if (!_formKey.currentState!.validate()) return;

    final htmlDescription =
        DailyTimesheetModel.plainTextToHtml(_descriptionController.text);
    final dateStr = DateFormat('yyyy-MM-dd').format(_selectedDate);

    context.read<DailyTimesheetBloc>().add(
          SaveDailyTimesheetEvent(
            date: dateStr,
            htmlDescription: htmlDescription,
            existingAttachments: List<String>.from(_existingAttachments),
            newFiles: List<LocalAttachmentFile>.from(_newFiles),
            editingEntry: widget.editingEntry,
          ),
        );
  }

  String _formatBytes(int? bytes) {
    if (bytes == null || bytes <= 0) return '';
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) {
      return '${(bytes / 1024).toStringAsFixed(1)} KB';
    }
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  bool _isCurrentlyCheckedIn(CheckInUserState state) {
    if (state is CheckInLoaded) return state.isCheckedIn;
    if (state is CheckInLoading) return state.previousState?.isCheckedIn ?? false;
    if (state is CheckInError) return state.previousState?.isCheckedIn ?? false;
    return false;
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<CheckInBloc, CheckInUserState>(
      listener: (context, checkInState) {
        if (!_isCheckingOut) return;

        if (checkInState is CheckInLoaded && checkInState.isFromToggle) {
          _isCheckingOut = false;
          AppSnackBar.show(
            context,
            message: 'Daily timesheet submitted & checked out successfully',
            type: SnackBarType.success,
          );
          Navigator.pop(context, true);
        } else if (checkInState is CheckInError) {
          _isCheckingOut = false;
          AppSnackBar.show(
            context,
            message:
                'Timesheet saved, but check-out failed: ${checkInState.message}',
            type: SnackBarType.warning,
          );
          Navigator.pop(context, true);
        }
      },
      child: BlocConsumer<DailyTimesheetBloc, DailyTimesheetState>(
        listener: (context, state) {
          if (state is DailyTimesheetFormSuccess) {
            if (_isCheckoutFlow) {
              final checkInBloc = context.read<CheckInBloc>();
              if (_isCurrentlyCheckedIn(checkInBloc.state)) {
                setState(() => _isCheckingOut = true);
                checkInBloc.add(ToggleCheckIn());
                return;
              }
            }
            AppSnackBar.show(
              context,
              message: state.message,
              type: SnackBarType.success,
            );
            Navigator.pop(context, true);
          } else if (state is DailyTimesheetFormError) {
            AppSnackBar.show(
              context,
              message: state.message,
              type: SnackBarType.error,
            );
          }
        },
        builder: (context, state) {
          final isSubmitting =
              state is DailyTimesheetFormSubmitting || _isCheckingOut;
          final submittingText = _isCheckingOut
              ? 'Checking out...'
              : (state is DailyTimesheetFormSubmitting
                  ? state.statusText
                  : 'Saving...');

          return Scaffold(
            backgroundColor: const Color(0xFFF8FAFC),
            appBar: CommonAppBar(
              title: _isEdit
                  ? 'Edit Daily Timesheet'
                  : (_isCheckoutFlow
                      ? 'Timesheet & Check Out'
                      : 'Add Daily Timesheet'),
            ),
            body: Stack(
              children: [
                Form(
                  key: _formKey,
                  child: ListView(
                    padding: EdgeInsets.fromLTRB(
                      Responsive.h(16),
                      Responsive.h(16),
                      Responsive.h(16),
                      Responsive.h(100),
                    ),
                    children: [
                      if (_isCheckoutFlow) ...[
                        Container(
                          margin: EdgeInsets.only(bottom: Responsive.h(14)),
                          padding: EdgeInsets.all(Responsive.h(12)),
                          decoration: BoxDecoration(
                            color: const Color(0xFFFFF7ED),
                            borderRadius:
                                BorderRadius.circular(Responsive.h(12)),
                            border: Border.all(
                              color: const Color(0xFFFED7AA),
                            ),
                          ),
                          child: Row(
                            children: [
                              Icon(
                                Icons.logout_rounded,
                                size: Responsive.h(18),
                                color: const Color(0xFFC2410C),
                              ),
                              SizedBox(width: Responsive.h(10)),
                              Expanded(
                                child: Text(
                                  'Fill in your daily timesheet to submit and complete check-out.',
                                  style: TextStyle(
                                    fontSize: Responsive.h(12),
                                    fontWeight: FontWeight.w500,
                                    color: const Color(0xFF9A3412),
                                    height: 1.35,
                                  ),
                                ),
                              ),
                            ],
                          ),
                        ),
                      ],
                      // 1. Date selector card
                    _buildCard(
                      label: 'DATE',
                      isRequired: true,
                      child: InkWell(
                        onTap: isSubmitting ? null : _pickDate,
                        borderRadius: BorderRadius.circular(Responsive.h(10)),
                        child: Container(
                          padding: EdgeInsets.symmetric(
                            horizontal: Responsive.h(12),
                            vertical: Responsive.h(13),
                          ),
                          decoration: BoxDecoration(
                            color: const Color(0xFFF8FAFC),
                            borderRadius:
                                BorderRadius.circular(Responsive.h(10)),
                            border: Border.all(
                              color: const Color(0xFFE2E8F0),
                              width: 1,
                            ),
                          ),
                          child: Row(
                            children: [
                              Container(
                                padding: EdgeInsets.all(Responsive.h(7)),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFEFF6FF),
                                  borderRadius:
                                      BorderRadius.circular(Responsive.h(8)),
                                ),
                                child: Icon(
                                  Icons.calendar_today_rounded,
                                  size: Responsive.h(17),
                                  color: AppColors.primary,
                                ),
                              ),
                              SizedBox(width: Responsive.h(12)),
                              Expanded(
                                child: Column(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Text(
                                      DateFormat('EEEE, dd MMM yyyy')
                                          .format(_selectedDate),
                                      style: TextStyle(
                                        fontSize: Responsive.h(13.5),
                                        fontWeight: FontWeight.w700,
                                        color: const Color(0xFF0F172A),
                                      ),
                                    ),
                                    Text(
                                      'Tap to change date',
                                      style: TextStyle(
                                        fontSize: Responsive.h(11),
                                        color: const Color(0xFF64748B),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                              Icon(
                                Icons.chevron_right_rounded,
                                color: const Color(0xFF94A3B8),
                                size: Responsive.h(22),
                              ),
                            ],
                          ),
                        ),
                      ),
                    ),

                    SizedBox(height: Responsive.h(14)),

                    // 2. Work Description card
                    _buildCard(
                      label: 'WORK DESCRIPTION',
                      isRequired: true,
                      child: TextFormField(
                        controller: _descriptionController,
                        enabled: !isSubmitting,
                        minLines: 6,
                        maxLines: 14,
                        textInputAction: TextInputAction.newline,
                        style: TextStyle(
                          fontSize: Responsive.h(13),
                          color: const Color(0xFF0F172A),
                          height: 1.5,
                        ),
                        decoration: InputDecoration(
                          hintText:
                              'Describe the tasks and work completed today...',
                          hintStyle: TextStyle(
                            fontSize: Responsive.h(12.5),
                            color: const Color(0xFF94A3B8),
                          ),
                          filled: true,
                          fillColor: const Color(0xFFF8FAFC),
                          contentPadding: EdgeInsets.all(Responsive.h(12)),
                          border: OutlineInputBorder(
                            borderRadius:
                                BorderRadius.circular(Responsive.h(10)),
                            borderSide:
                                const BorderSide(color: Color(0xFFE2E8F0)),
                          ),
                          enabledBorder: OutlineInputBorder(
                            borderRadius:
                                BorderRadius.circular(Responsive.h(10)),
                            borderSide:
                                const BorderSide(color: Color(0xFFE2E8F0)),
                          ),
                          focusedBorder: OutlineInputBorder(
                            borderRadius:
                                BorderRadius.circular(Responsive.h(10)),
                            borderSide: const BorderSide(
                              color: AppColors.primary,
                              width: 1.3,
                            ),
                          ),
                        ),
                        validator: (value) {
                          if (value == null || value.trim().isEmpty) {
                            return 'Please enter your work description';
                          }
                          return null;
                        },
                      ),
                    ),

                    SizedBox(height: Responsive.h(14)),

                    // 3. Attachments card
                    _buildCard(
                      label:
                          'ATTACHMENTS (${_existingAttachments.length + _newFiles.length})',
                      trailing: TextButton.icon(
                        onPressed: isSubmitting ? null : _showAttachmentOptions,
                        icon: Icon(Icons.add_rounded, size: Responsive.h(16)),
                        label: Text(
                          'Add',
                          style: TextStyle(
                            fontSize: Responsive.h(12),
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        style: TextButton.styleFrom(
                          foregroundColor: AppColors.primary,
                          padding: EdgeInsets.symmetric(
                            horizontal: Responsive.h(8),
                            vertical: Responsive.h(2),
                          ),
                          minimumSize: Size.zero,
                          tapTargetSize: MaterialTapTargetSize.shrinkWrap,
                        ),
                      ),
                      child: Column(
                        children: [
                          if (_existingAttachments.isEmpty && _newFiles.isEmpty)
                            InkWell(
                              onTap:
                                  isSubmitting ? null : _showAttachmentOptions,
                              borderRadius:
                                  BorderRadius.circular(Responsive.h(10)),
                              child: Container(
                                width: double.infinity,
                                padding: EdgeInsets.symmetric(
                                  vertical: Responsive.h(20),
                                  horizontal: Responsive.h(12),
                                ),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF8FAFC),
                                  borderRadius:
                                      BorderRadius.circular(Responsive.h(10)),
                                  border: Border.all(
                                    color: const Color(0xFFCBD5E1),
                                    width: 1,
                                  ),
                                ),
                                child: Column(
                                  children: [
                                    Icon(
                                      Icons.cloud_upload_outlined,
                                      size: Responsive.h(30),
                                      color: const Color(0xFF64748B),
                                    ),
                                    SizedBox(height: Responsive.h(6)),
                                    Text(
                                      'Tap to attach images or documents',
                                      style: TextStyle(
                                        fontSize: Responsive.h(12.5),
                                        fontWeight: FontWeight.w600,
                                        color: const Color(0xFF334155),
                                      ),
                                    ),
                                    SizedBox(height: Responsive.h(2)),
                                    Text(
                                      'Optional · JPG, PNG, PDF, DOC, XLS',
                                      style: TextStyle(
                                        fontSize: Responsive.h(11),
                                        color: const Color(0xFF94A3B8),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            )
                          else ...[
                            // Existing uploaded attachments
                            for (var i = 0;
                                i < _existingAttachments.length;
                                i++) ...[
                              _buildExistingAttachmentRow(
                                _existingAttachments[i],
                                onRemove: isSubmitting
                                    ? null
                                    : () => setState(
                                          () =>
                                              _existingAttachments.removeAt(i),
                                        ),
                              ),
                              SizedBox(height: Responsive.h(8)),
                            ],

                            // Newly selected local files
                            for (var i = 0; i < _newFiles.length; i++) ...[
                              _buildLocalAttachmentRow(
                                _newFiles[i],
                                onRemove: isSubmitting
                                    ? null
                                    : () =>
                                        setState(() => _newFiles.removeAt(i)),
                              ),
                              SizedBox(height: Responsive.h(8)),
                            ],
                          ],
                        ],
                      ),
                    ),
                  ],
                ),
              ),

              // Sticky bottom submit bar
              Positioned(
                left: 0,
                right: 0,
                bottom: 0,
                child: Container(
                  padding: EdgeInsets.fromLTRB(
                    Responsive.h(16),
                    Responsive.h(10),
                    Responsive.h(16),
                    Responsive.h(12),
                  ),
                  decoration: const BoxDecoration(
                    color: Colors.white,
                    border: Border(
                      top: BorderSide(color: Color(0xFFE2E8F0)),
                    ),
                  ),
                  child: SafeArea(
                    top: false,
                    child: SizedBox(
                      height: Responsive.h(46),
                      width: double.infinity,
                      child: ElevatedButton(
                        onPressed: isSubmitting ? null : _submit,
                        style: ElevatedButton.styleFrom(
                          backgroundColor: AppColors.primary,
                          disabledBackgroundColor:
                              AppColors.primary.withValues(alpha: 0.65),
                          foregroundColor: Colors.white,
                          elevation: 0,
                          shape: RoundedRectangleBorder(
                            borderRadius:
                                BorderRadius.circular(Responsive.h(10)),
                          ),
                        ),
                        child: isSubmitting
                            ? Row(
                                mainAxisAlignment: MainAxisAlignment.center,
                                children: [
                                  const SizedBox(
                                    width: 18,
                                    height: 18,
                                    child: CircularProgressIndicator(
                                      strokeWidth: 2.2,
                                      color: Colors.white,
                                    ),
                                  ),
                                  SizedBox(width: Responsive.h(10)),
                                  Text(
                                    submittingText,
                                    style: TextStyle(
                                      fontSize: Responsive.h(13.5),
                                      fontWeight: FontWeight.w600,
                                      color: Colors.white,
                                    ),
                                  ),
                                ],
                              )
                            : Text(
                                _isEdit
                                    ? 'Update Timesheet'
                                    : (_isCheckoutFlow
                                        ? 'Submit & Check Out'
                                        : 'Save Timesheet'),
                                style: TextStyle(
                                  fontSize: Responsive.h(14),
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                      ),
                    ),
                  ),
                ),
              ),
            ],
          ),
        );
        },
      ),
    );
  }

  Widget _buildCard({
    required String label,
    bool isRequired = false,
    Widget? trailing,
    required Widget child,
  }) {
    return Container(
      padding: EdgeInsets.all(Responsive.h(14)),
      decoration: BoxDecoration(
        color: Colors.white,
        borderRadius: BorderRadius.circular(Responsive.h(14)),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Text(
                label,
                style: TextStyle(
                  fontSize: Responsive.h(10.5),
                  fontWeight: FontWeight.w700,
                  color: const Color(0xFF64748B),
                  letterSpacing: 0.7,
                ),
              ),
              if (isRequired)
                Text(
                  ' *',
                  style: TextStyle(
                    fontSize: Responsive.h(11),
                    fontWeight: FontWeight.w700,
                    color: AppColors.error,
                  ),
                ),
              const Spacer(),
              if (trailing != null) trailing,
            ],
          ),
          SizedBox(height: Responsive.h(10)),
          child,
        ],
      ),
    );
  }

  Widget _buildExistingAttachmentRow(
    String url, {
    required VoidCallback? onRemove,
  }) {
    final isImg = DailyTimesheetModel.isImageUrl(url);
    final name = DailyTimesheetModel.fileNameFromUrl(url);

    return Container(
      padding: EdgeInsets.all(Responsive.h(8)),
      decoration: BoxDecoration(
        color: const Color(0xFFF8FAFC),
        borderRadius: BorderRadius.circular(Responsive.h(9)),
        border: Border.all(color: const Color(0xFFE2E8F0)),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(Responsive.h(6)),
            child: isImg
                ? Image.network(
                    url,
                    width: Responsive.h(40),
                    height: Responsive.h(40),
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => _fileThumbFallback(isImg),
                  )
                : _fileThumbFallback(false),
          ),
          SizedBox(width: Responsive.h(10)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: Responsive.h(12),
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF1E293B),
                  ),
                ),
                Text(
                  'Uploaded',
                  style: TextStyle(
                    fontSize: Responsive.h(10.5),
                    color: const Color(0xFF16A34A),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onRemove,
            icon: Icon(
              Icons.close_rounded,
              size: Responsive.h(18),
              color: const Color(0xFFDC2626),
            ),
            tooltip: 'Remove',
          ),
        ],
      ),
    );
  }

  Widget _buildLocalAttachmentRow(
    LocalAttachmentFile file, {
    required VoidCallback? onRemove,
  }) {
    final isImg = DailyTimesheetModel.isImageUrl(file.name);
    final sizeText = _formatBytes(file.sizeBytes);

    return Container(
      padding: EdgeInsets.all(Responsive.h(8)),
      decoration: BoxDecoration(
        color: const Color(0xFFEFF6FF),
        borderRadius: BorderRadius.circular(Responsive.h(9)),
        border: Border.all(color: const Color(0xFFBFDBFE)),
      ),
      child: Row(
        children: [
          ClipRRect(
            borderRadius: BorderRadius.circular(Responsive.h(6)),
            child: isImg
                ? Image.file(
                    File(file.path),
                    width: Responsive.h(40),
                    height: Responsive.h(40),
                    fit: BoxFit.cover,
                    errorBuilder: (_, __, ___) => _fileThumbFallback(true),
                  )
                : _fileThumbFallback(false),
          ),
          SizedBox(width: Responsive.h(10)),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  file.name,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    fontSize: Responsive.h(12),
                    fontWeight: FontWeight.w600,
                    color: const Color(0xFF1E293B),
                  ),
                ),
                Text(
                  sizeText.isNotEmpty ? 'Ready to upload · $sizeText' : 'Ready to upload',
                  style: TextStyle(
                    fontSize: Responsive.h(10.5),
                    color: const Color(0xFF1D4ED8),
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ],
            ),
          ),
          IconButton(
            onPressed: onRemove,
            icon: Icon(
              Icons.close_rounded,
              size: Responsive.h(18),
              color: const Color(0xFFDC2626),
            ),
            tooltip: 'Remove',
          ),
        ],
      ),
    );
  }

  Widget _fileThumbFallback(bool isImg) {
    return Container(
      width: Responsive.h(40),
      height: Responsive.h(40),
      color: const Color(0xFFE2E8F0),
      child: Icon(
        isImg ? Icons.image_rounded : Icons.insert_drive_file_rounded,
        size: Responsive.h(20),
        color: const Color(0xFF64748B),
      ),
    );
  }
}
