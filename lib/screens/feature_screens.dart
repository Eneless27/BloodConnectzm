import 'package:flutter/material.dart';

import '../app_theme.dart';
import '../data/app_repository.dart';
import '../data/facility_directory.dart';
import 'facility_picker.dart';

const _bloodGroups = ['A+', 'A−', 'B+', 'B−', 'AB+', 'AB−', 'O+', 'O−'];

class RequestFormScreen extends StatefulWidget {
  const RequestFormScreen(
      {super.key, required this.repository, required this.session});

  final AppRepository repository;
  final AuthSession session;

  @override
  State<RequestFormScreen> createState() => _RequestFormScreenState();
}

class _RequestFormScreenState extends State<RequestFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _facilityPhoneController = TextEditingController();
  final _contactNameController = TextEditingController();
  final _contactPhoneController = TextEditingController();
  final _notesController = TextEditingController();

  String _bloodGroup = 'O+';
  HealthFacility? _selectedFacility;
  String _urgency = 'Routine';
  int _units = 1;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _contactNameController.text = widget.session.name;
  }

  @override
  void dispose() {
    _facilityPhoneController.dispose();
    _contactNameController.dispose();
    _contactPhoneController.dispose();
    _notesController.dispose();
    super.dispose();
  }

  Future<void> _submit() async {
    if (_selectedFacility == null) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content:
              Text('Choose the hospital or clinic caring for the patient.')));
      return;
    }
    if (!_formKey.currentState!.validate()) return;
    if (widget.session.isPreview) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content:
              Text('Demo only: this request will not be saved to Firebase.')));
    }
    setState(() => _saving = true);
    try {
      await widget.repository.createBloodRequest(
        uid: widget.session.uid,
        facilityId: _selectedFacility!.id,
        bloodGroup: _bloodGroup,
        units: _units,
        province: _selectedFacility!.province,
        district: _selectedFacility!.district,
        facilityName: _selectedFacility!.name,
        facilityType: _selectedFacility!.type,
        urgency: _urgency,
        facilityPhone: _facilityPhoneController.text,
        contactName: _contactNameController.text,
        contactPhone: _contactPhoneController.text,
        notes: _notesController.text,
      );
      if (mounted) Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content: Text('Could not submit the request. Please try again.')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Request blood')),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
          children: [
            const _NoticeCard(
              icon: Icons.verified_user_outlined,
              title: 'Requests are reviewed first',
              message:
                  'Your request stays private until facility staff confirm it. An administrator can review it if staff are not using the app.',
            ),
            const SizedBox(height: 10),
            const _NoticeCard(
              icon: Icons.local_hospital_outlined,
              title: 'The facility coordinates every transfusion',
              message:
                  'The person needing blood should be under care at the named hospital or clinic. The facility and its authorized blood service arrange donation, screen the blood, check recipient compatibility, and decide whether to transfuse. Do not arrange direct donor-to-recipient handover.',
            ),
            const SizedBox(height: 18),
            _SectionLabel('Blood request'),
            const SizedBox(height: 10),
            DropdownButtonFormField<String>(
              value: _bloodGroup,
              decoration: const InputDecoration(labelText: 'Blood group'),
              items: [
                for (final group in _bloodGroups)
                  DropdownMenuItem(value: group, child: Text(group))
              ],
              onChanged: (value) =>
                  setState(() => _bloodGroup = value ?? _bloodGroup),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<int>(
              value: _units,
              decoration: const InputDecoration(labelText: 'Units needed'),
              items: [
                for (var units = 1; units <= 10; units++)
                  DropdownMenuItem(value: units, child: Text('$units'))
              ],
              onChanged: (value) => setState(() => _units = value ?? _units),
            ),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: _urgency,
              decoration: const InputDecoration(labelText: 'Urgency'),
              items: const [
                DropdownMenuItem(value: 'Routine', child: Text('Routine')),
                DropdownMenuItem(value: 'Urgent', child: Text('Urgent')),
              ],
              onChanged: (value) =>
                  setState(() => _urgency = value ?? _urgency),
            ),
            const SizedBox(height: 20),
            _SectionLabel('Healthcare facility'),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: () async {
                final facility = await showFacilityPicker(
                  context,
                  initialProvince: _selectedFacility?.province,
                  initialDistrict: _selectedFacility?.district,
                );
                if (facility == null || !mounted) return;
                setState(() {
                  _selectedFacility = facility;
                  _facilityPhoneController.text = facility.phone;
                });
              },
              icon: const Icon(Icons.local_hospital_outlined),
              label: Text(_selectedFacility == null
                  ? 'Choose a hospital or clinic'
                  : 'Change selected facility'),
            ),
            if (_selectedFacility != null) ...[
              const SizedBox(height: 9),
              Card(
                child: ListTile(
                  leading: const Icon(Icons.verified_outlined,
                      color: AppColors.green),
                  title: Text(_selectedFacility!.name),
                  subtitle: Text(
                      '${_selectedFacility!.type} · ${_selectedFacility!.district}, ${_selectedFacility!.province}'),
                ),
              ),
            ],
            const SizedBox(height: 12),
            TextFormField(
              controller: _facilityPhoneController,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(
                  labelText: 'Facility phone',
                  helperText:
                      'Confirm this number if the registry entry is blank or outdated.'),
              validator: _required,
            ),
            const SizedBox(height: 20),
            _SectionLabel('Your contact details'),
            const SizedBox(height: 10),
            TextFormField(
              controller: _contactNameController,
              textCapitalization: TextCapitalization.words,
              decoration: const InputDecoration(labelText: 'Contact name'),
              validator: _required,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _contactPhoneController,
              keyboardType: TextInputType.phone,
              decoration: const InputDecoration(labelText: 'Contact phone'),
              validator: _required,
            ),
            const SizedBox(height: 12),
            TextFormField(
              controller: _notesController,
              minLines: 2,
              maxLines: 4,
              maxLength: 500,
              decoration: const InputDecoration(
                labelText: 'Additional information (optional)',
                helperText:
                    'Do not include patient names, ID numbers, or medical records.',
                alignLabelWithHint: true,
              ),
            ),
            const SizedBox(height: 8),
            FilledButton.icon(
              onPressed: _saving ? null : _submit,
              style: FilledButton.styleFrom(
                  backgroundColor: AppColors.red,
                  padding: const EdgeInsets.symmetric(vertical: 15)),
              icon: _saving
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                          strokeWidth: 2, color: Colors.white))
                  : const Icon(Icons.send_rounded),
              label: Text(_saving ? 'Submitting…' : 'Submit for verification'),
            ),
          ],
        ),
      ),
    );
  }
}

class DonorRegistrationScreen extends StatefulWidget {
  const DonorRegistrationScreen(
      {super.key, required this.repository, required this.session});

  final AppRepository repository;
  final AuthSession session;

  @override
  State<DonorRegistrationScreen> createState() =>
      _DonorRegistrationScreenState();
}

class _DonorRegistrationScreenState extends State<DonorRegistrationScreen> {
  String _bloodGroup = 'O+';
  String _province = 'Lusaka';
  String _district = 'Lusaka';
  bool _available = true;
  bool _alertOptIn = true;
  bool _shareContact = false;
  bool _saving = false;
  List<String> _districtOptions = zambiaDistricts;

  @override
  void initState() {
    super.initState();
    _loadDistricts(_province);
  }

  Future<void> _loadDistricts(String province) async {
    try {
      final facilities = await HealthFacilityDirectory().load();
      final districts = facilities
          .where((facility) => facility.province == province)
          .map((facility) => facility.district)
          .toSet()
          .toList()
        ..sort();
      if (!mounted || _province != province || districts.isEmpty) return;
      setState(() {
        _districtOptions = districts;
        if (!districts.contains(_district)) _district = districts.first;
      });
    } catch (_) {
      // The existing province and district choices remain available offline.
    }
  }

  void _selectProvince(String? province) {
    if (province == null) return;
    setState(() => _province = province);
    _loadDistricts(province);
  }

  Future<void> _save() async {
    if (widget.session.isPreview) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text(
              'Demo only: donor profile changes are not saved to Firebase.')));
      return;
    }
    setState(() => _saving = true);
    try {
      await widget.repository.saveDonorProfile(
        uid: widget.session.uid,
        bloodGroup: _bloodGroup,
        province: _province,
        district: _district,
        available: _available,
        alertOptIn: _alertOptIn,
        shareContact: _shareContact,
      );
      if (mounted) Navigator.of(context).pop(true);
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
            content:
                Text('Could not save your donor profile. Please try again.')),
      );
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Donor profile')),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(20, 8, 20, 28),
        children: [
          if (widget.session.isPreview) ...[
            const _NoticeCard(
              icon: Icons.visibility_outlined,
              title: 'Demo profile',
              message:
                  'Changes here are for the demo and are not saved. Sign in with a real account to save your donor profile.',
            ),
            const SizedBox(height: 10),
          ],
          const _NoticeCard(
            icon: Icons.volunteer_activism_outlined,
            title: 'You stay in control',
            message:
                'Choose whether you are available and whether you want alerts about approved requests.',
          ),
          const SizedBox(height: 18),
          DropdownButtonFormField<String>(
            value: _bloodGroup,
            decoration: const InputDecoration(labelText: 'Blood group'),
            items: [
              for (final group in _bloodGroups)
                DropdownMenuItem(value: group, child: Text(group))
            ],
            onChanged: (value) =>
                setState(() => _bloodGroup = value ?? _bloodGroup),
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: _province,
            decoration: const InputDecoration(labelText: 'Province'),
            items: [
              for (final province in zambiaProvinces)
                DropdownMenuItem(value: province, child: Text(province))
            ],
            onChanged: _selectProvince,
          ),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(
            value: _district,
            decoration: const InputDecoration(labelText: 'District'),
            items: [
              for (final district in _districtOptions)
                DropdownMenuItem(value: district, child: Text(district))
            ],
            onChanged: (value) =>
                setState(() => _district = value ?? _district),
          ),
          const SizedBox(height: 14),
          _PreferenceTile(
            title: 'Available to donate',
            subtitle: 'Your profile can appear in relevant donor searches.',
            value: _available,
            onChanged: (value) => setState(() => _available = value),
          ),
          _PreferenceTile(
            title: 'Receive matching alerts',
            subtitle: 'Get notified when a nearby request is approved.',
            value: _alertOptIn,
            onChanged: (value) => setState(() => _alertOptIn = value),
          ),
          _PreferenceTile(
            title: 'Allow contact sharing',
            subtitle:
                'You can choose whether to share contact details when responding to a request.',
            value: _shareContact,
            onChanged: (value) => setState(() => _shareContact = value),
          ),
          const SizedBox(height: 15),
          FilledButton(
            onPressed: _saving ? null : _save,
            style: FilledButton.styleFrom(
                backgroundColor: AppColors.red,
                padding: const EdgeInsets.symmetric(vertical: 15)),
            child: Text(_saving ? 'Saving…' : 'Save donor profile'),
          ),
        ],
      ),
    );
  }
}

class DiscoveryScreen extends StatefulWidget {
  const DiscoveryScreen(
      {super.key, required this.repository, required this.session});

  final AppRepository repository;
  final AuthSession session;

  @override
  State<DiscoveryScreen> createState() => _DiscoveryScreenState();
}

class _DiscoveryScreenState extends State<DiscoveryScreen> {
  String _bloodGroup = 'O+';
  String _province = 'Lusaka';
  List<DonorRecord> _donors = const [];
  bool _searched = false;
  bool _searching = false;
  String? _searchError;

  Future<void> _search() async {
    setState(() {
      _searching = true;
      _searched = true;
      _searchError = null;
    });
    try {
      final donors = await widget.repository.findDonors(
          bloodGroup: _bloodGroup,
          province: _province,
          preview: widget.session.isPreview);
      if (mounted) setState(() => _donors = donors);
    } catch (_) {
      if (mounted)
        setState(
            () => _searchError = 'Could not load donors. Please try again.');
    } finally {
      if (mounted) setState(() => _searching = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (widget.session.role == UserRole.donor) {
      return _FeatureFrame(
        title: 'Opportunities',
        subtitle: 'Facility-verified requests in your community.',
        child: FutureBuilder<List<BloodRequestRecord>>(
          future: widget.repository.requests(
              admin: false, uid: widget.session.uid, status: 'visibleToDonors'),
          builder: (context, snapshot) {
            if (snapshot.connectionState == ConnectionState.waiting)
              return const _FeatureLoading();
            if (snapshot.hasError)
              return const _FeatureEmpty(
                  title: 'Could not load requests',
                  message: 'Check your connection and try again.');
            final requests = snapshot.data ?? const <BloodRequestRecord>[];
            if (requests.isEmpty)
              return const _FeatureEmpty(
                  title: 'No approved requests yet',
                  message:
                      'New opportunities will appear here after they have been verified.');
            return Column(
              children: [
                const _NoticeCard(
                  icon: Icons.health_and_safety_outlined,
                  title: 'Donate through the facility',
                  message:
                      'Coordinate through the named hospital or clinic and its authorized blood service. Staff arrange donation, screen the blood, and check recipient compatibility before the clinical team decides whether to transfuse. Never hand blood directly to a recipient.',
                ),
                const SizedBox(height: 14),
                for (final request in requests) ...[
                  _RequestOpportunityCard(request: request),
                  const SizedBox(height: 10),
                ],
              ],
            );
          },
        ),
      );
    }

    return _FeatureFrame(
      title: 'Find donors',
      subtitle: 'Search volunteers by blood group and province.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          const _NoticeCard(
            icon: Icons.health_and_safety_outlined,
            title: 'A connection aid only',
            message:
                'The person needing blood should be assessed at the named hospital or clinic. Its authorized blood service handles donation and screening, and healthcare staff check compatibility before deciding whether to transfuse. A search result is not approval to transfuse.',
          ),
          const SizedBox(height: 15),
          DropdownButtonFormField<String>(
            value: _bloodGroup,
            decoration:
                const InputDecoration(labelText: 'Requested blood group'),
            items: [
              for (final group in _bloodGroups)
                DropdownMenuItem(value: group, child: Text(group))
            ],
            onChanged: (value) =>
                setState(() => _bloodGroup = value ?? _bloodGroup),
          ),
          const SizedBox(height: 11),
          DropdownButtonFormField<String>(
            value: _province,
            decoration: const InputDecoration(labelText: 'Province'),
            items: [
              for (final province in zambiaProvinces)
                DropdownMenuItem(value: province, child: Text(province))
            ],
            onChanged: (value) =>
                setState(() => _province = value ?? _province),
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: _searching ? null : _search,
            style: FilledButton.styleFrom(
                backgroundColor: AppColors.red,
                padding: const EdgeInsets.symmetric(vertical: 14)),
            icon: const Icon(Icons.search_rounded),
            label: Text(_searching ? 'Searching…' : 'Search volunteers'),
          ),
          const SizedBox(height: 15),
          if (_searching) const _FeatureLoading(),
          if (_searchError != null)
            _FeatureEmpty(title: 'Search unavailable', message: _searchError!),
          if (!_searching &&
              _searchError == null &&
              _searched &&
              _donors.isEmpty)
            const _FeatureEmpty(
                title: 'No matching volunteers',
                message: 'Try another province or search again later.'),
          if (!_searching && _searchError == null && _donors.isNotEmpty)
            for (var index = 0; index < _donors.length; index++) ...[
              Card(
                child: ListTile(
                  leading: const CircleAvatar(
                      backgroundColor: AppColors.paleRed,
                      child: Icon(Icons.favorite_outline_rounded,
                          color: AppColors.red)),
                  title: Text('Volunteer ${index + 1}',
                      style: const TextStyle(fontWeight: FontWeight.w700)),
                  subtitle: Text(
                      '${_donors[index].bloodGroup} · ${_donors[index].district}, ${_donors[index].province}'),
                ),
              ),
              const SizedBox(height: 9),
            ],
        ],
      ),
    );
  }
}

class ActivityScreen extends StatefulWidget {
  const ActivityScreen(
      {super.key, required this.repository, required this.session});

  final AppRepository repository;
  final AuthSession session;

  @override
  State<ActivityScreen> createState() => _ActivityScreenState();
}

class _ActivityScreenState extends State<ActivityScreen> {
  late Future<List<Map<String, dynamic>>> _donations;
  late Future<List<Map<String, dynamic>>> _notifications;
  bool _saving = false;

  @override
  void initState() {
    super.initState();
    _load();
  }

  void _load() {
    _donations = widget.repository.donations(widget.session.uid);
    _notifications = widget.repository.notifications(widget.session.uid);
  }

  Future<void> _recordDonation() async {
    final formKey = GlobalKey<FormState>();
    final facilityController = TextEditingController();
    var units = 1;
    var donatedAt = DateTime.now();

    final draft = await showDialog<_DonationDraft>(
      context: context,
      builder: (dialogContext) => StatefulBuilder(
        builder: (context, setDialogState) => AlertDialog(
          title: const Text('Record a donation'),
          content: Form(
            key: formKey,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                TextFormField(
                  controller: facilityController,
                  textCapitalization: TextCapitalization.words,
                  decoration:
                      const InputDecoration(labelText: 'Healthcare facility'),
                  validator: _required,
                ),
                const SizedBox(height: 11),
                DropdownButtonFormField<int>(
                  value: units,
                  decoration: const InputDecoration(labelText: 'Units donated'),
                  items: [
                    for (var count = 1; count <= 5; count++)
                      DropdownMenuItem(value: count, child: Text('$count'))
                  ],
                  onChanged: (value) =>
                      setDialogState(() => units = value ?? units),
                ),
                const SizedBox(height: 8),
                TextButton.icon(
                  onPressed: () async {
                    final selected = await showDatePicker(
                      context: dialogContext,
                      initialDate: donatedAt,
                      firstDate: DateTime(2000),
                      lastDate: DateTime.now(),
                    );
                    if (selected != null)
                      setDialogState(() => donatedAt = selected);
                  },
                  icon: const Icon(Icons.calendar_today_outlined, size: 17),
                  label: Text(
                      'Date: ${donatedAt.toLocal().toString().split(' ').first}'),
                ),
              ],
            ),
          ),
          actions: [
            TextButton(
                onPressed: () => Navigator.pop(dialogContext),
                child: const Text('Cancel')),
            FilledButton(
              style: FilledButton.styleFrom(backgroundColor: AppColors.red),
              onPressed: () {
                if (formKey.currentState!.validate()) {
                  Navigator.pop(
                      dialogContext,
                      _DonationDraft(
                          facilityController.text.trim(), donatedAt, units));
                }
              },
              child: const Text('Save donation'),
            ),
          ],
        ),
      ),
    );
    facilityController.dispose();
    if (draft == null) return;

    setState(() => _saving = true);
    try {
      await widget.repository.recordDonation(
        uid: widget.session.uid,
        facility: draft.facility,
        donatedAt: draft.donatedAt,
        units: draft.units,
      );
      if (!mounted) return;
      setState(_load);
      ScaffoldMessenger.of(context)
          .showSnackBar(const SnackBar(content: Text('Donation recorded.')));
    } catch (_) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(
          content: Text('Could not record this donation. Please try again.')));
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return _FeatureFrame(
      title: 'Activity',
      subtitle: 'Your donation history and recent alerts.',
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            children: [
              const Expanded(child: _SectionLabel('Donation history')),
              TextButton.icon(
                onPressed: _saving ? null : _recordDonation,
                icon: const Icon(Icons.add_rounded, size: 17),
                label: Text(_saving ? 'Saving…' : 'Record donation'),
              ),
            ],
          ),
          const SizedBox(height: 9),
          FutureBuilder<List<Map<String, dynamic>>>(
            future: _donations,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting)
                return const _FeatureLoading();
              if (snapshot.hasError)
                return const _FeatureEmpty(
                    title: 'History unavailable',
                    message: 'Could not load your donation records.');
              final records = snapshot.data ?? const <Map<String, dynamic>>[];
              if (records.isEmpty)
                return const _FeatureEmpty(
                    title: 'No donations recorded',
                    message: 'Donations you record will appear here.');
              return Column(
                children: [
                  for (final record in records) ...[
                    Card(
                      child: ListTile(
                        leading: const CircleAvatar(
                            backgroundColor: AppColors.paleRed,
                            child: Icon(Icons.favorite_rounded,
                                color: AppColors.red)),
                        title: Text(
                            record['facilityName'] as String? ??
                                'Healthcare facility',
                            style:
                                const TextStyle(fontWeight: FontWeight.w700)),
                        subtitle: Text(
                            '${record['units'] ?? 1} unit${record['units'] == 1 ? '' : 's'} donated'),
                      ),
                    ),
                    const SizedBox(height: 8),
                  ],
                ],
              );
            },
          ),
          const SizedBox(height: 18),
          const _SectionLabel('Recent alerts'),
          const SizedBox(height: 9),
          FutureBuilder<List<Map<String, dynamic>>>(
            future: _notifications,
            builder: (context, snapshot) {
              if (snapshot.connectionState == ConnectionState.waiting)
                return const _FeatureLoading();
              if (snapshot.hasError)
                return const _FeatureEmpty(
                    title: 'Alerts unavailable',
                    message: 'Could not load your alerts.');
              final items = snapshot.data ?? const <Map<String, dynamic>>[];
              if (items.isEmpty)
                return const _FeatureEmpty(
                    title: 'No alerts yet',
                    message:
                        'Updates about matching requests will appear here.');
              return Column(
                children: [
                  for (final item in items) ...[
                    _NotificationTile(item: item),
                    const SizedBox(height: 8),
                  ],
                ],
              );
            },
          ),
        ],
      ),
    );
  }
}

class NotificationsScreen extends StatelessWidget {
  const NotificationsScreen(
      {super.key, required this.repository, required this.session});

  final AppRepository repository;
  final AuthSession session;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Notifications')),
      body: FutureBuilder<List<Map<String, dynamic>>>(
        future: repository.notifications(session.uid),
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting)
            return const Center(
                child: CircularProgressIndicator(strokeWidth: 2));
          if (snapshot.hasError)
            return const _FeatureEmpty(
                title: 'Notifications unavailable',
                message: 'Could not load notifications. Please try again.');
          final items = snapshot.data ?? const <Map<String, dynamic>>[];
          if (items.isEmpty)
            return const _FeatureEmpty(
                title: 'You are all caught up',
                message: 'New updates will appear here.');
          return ListView.separated(
            padding: const EdgeInsets.all(20),
            itemCount: items.length,
            separatorBuilder: (_, __) => const SizedBox(height: 9),
            itemBuilder: (context, index) =>
                _NotificationTile(item: items[index]),
          );
        },
      ),
    );
  }
}

class _DonationDraft {
  const _DonationDraft(this.facility, this.donatedAt, this.units);

  final String facility;
  final DateTime donatedAt;
  final int units;
}

class _RequestOpportunityCard extends StatelessWidget {
  const _RequestOpportunityCard({required this.request});

  final BloodRequestRecord request;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(15),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Text(request.bloodGroup,
                    style: const TextStyle(
                        fontSize: 19,
                        color: AppColors.red,
                        fontWeight: FontWeight.w800)),
                const SizedBox(width: 8),
                Text('${request.units} unit${request.units == 1 ? '' : 's'}'),
                const Spacer(),
                Text(request.urgency,
                    style: const TextStyle(
                        color: AppColors.green,
                        fontWeight: FontWeight.w700,
                        fontSize: 12)),
              ],
            ),
            const SizedBox(height: 8),
            Text(request.facilityName,
                style: const TextStyle(fontWeight: FontWeight.w700)),
            const SizedBox(height: 3),
            Text('${request.district}, ${request.province}',
                style: const TextStyle(color: AppColors.muted, fontSize: 12)),
            const SizedBox(height: 10),
            const Text(
                'Your profile may match this request, but clinical eligibility and compatibility are not confirmed. Contact the named facility through its own channels. The facility and authorized blood service handle donation, screening, compatibility checks, and the transfusion decision. Do not hand blood directly to a recipient.',
                style: TextStyle(
                    fontSize: 11, height: 1.4, color: AppColors.muted)),
          ],
        ),
      ),
    );
  }
}

class _NotificationTile extends StatelessWidget {
  const _NotificationTile({required this.item});

  final Map<String, dynamic> item;

  @override
  Widget build(BuildContext context) {
    final title = item['title'] as String? ?? 'BloodConnect update';
    final message = item['message'] as String? ?? 'You have a new update.';
    return Card(
      child: ListTile(
        leading: const CircleAvatar(
            backgroundColor: AppColors.paleBlue,
            child:
                Icon(Icons.notifications_none_rounded, color: AppColors.ink)),
        title: Text(title, style: const TextStyle(fontWeight: FontWeight.w700)),
        subtitle: Padding(
            padding: const EdgeInsets.only(top: 3), child: Text(message)),
      ),
    );
  }
}

class _FeatureFrame extends StatelessWidget {
  const _FeatureFrame(
      {required this.title, required this.subtitle, required this.child});

  final String title;
  final String subtitle;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return CustomScrollView(
      slivers: [
        SliverPadding(
          padding: const EdgeInsets.fromLTRB(20, 18, 20, 28),
          sliver: SliverList(
            delegate: SliverChildListDelegate([
              Text(title,
                  style: const TextStyle(
                      fontSize: 25,
                      fontWeight: FontWeight.w800,
                      letterSpacing: -.4)),
              const SizedBox(height: 5),
              Text(subtitle,
                  style: const TextStyle(color: AppColors.muted, height: 1.4)),
              const SizedBox(height: 18),
              child,
            ]),
          ),
        ),
      ],
    );
  }
}

class _NoticeCard extends StatelessWidget {
  const _NoticeCard(
      {required this.icon, required this.title, required this.message});

  final IconData icon;
  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
          color: AppColors.paleBlue, borderRadius: BorderRadius.circular(17)),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, color: AppColors.ink, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title,
                    style: const TextStyle(
                        fontSize: 12, fontWeight: FontWeight.w800)),
                const SizedBox(height: 3),
                Text(message,
                    style: const TextStyle(fontSize: 11, height: 1.4)),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _PreferenceTile extends StatelessWidget {
  const _PreferenceTile(
      {required this.title,
      required this.subtitle,
      required this.value,
      required this.onChanged});

  final String title;
  final String subtitle;
  final bool value;
  final ValueChanged<bool> onChanged;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: SwitchListTile.adaptive(
        title: Text(title,
            style: const TextStyle(fontSize: 13, fontWeight: FontWeight.w700)),
        subtitle: Text(subtitle, style: const TextStyle(fontSize: 11)),
        value: value,
        activeColor: AppColors.red,
        onChanged: onChanged,
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.label);

  final String label;

  @override
  Widget build(BuildContext context) => Text(label,
      style: const TextStyle(fontSize: 14, fontWeight: FontWeight.w800));
}

class _FeatureLoading extends StatelessWidget {
  const _FeatureLoading();

  @override
  Widget build(BuildContext context) => const Card(
      child: Padding(
          padding: EdgeInsets.all(22),
          child: Center(child: CircularProgressIndicator(strokeWidth: 2))));
}

class _FeatureEmpty extends StatelessWidget {
  const _FeatureEmpty({required this.title, required this.message});

  final String title;
  final String message;

  @override
  Widget build(BuildContext context) {
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(20),
        child: Column(
          children: [
            const Icon(Icons.inbox_outlined, size: 28, color: AppColors.muted),
            const SizedBox(height: 8),
            Text(title,
                textAlign: TextAlign.center,
                style: const TextStyle(fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text(message,
                textAlign: TextAlign.center,
                style: const TextStyle(color: AppColors.muted, fontSize: 12)),
          ],
        ),
      ),
    );
  }
}

String? _required(String? value) =>
    value == null || value.trim().isEmpty ? 'This field is required' : null;
