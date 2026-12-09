import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:yevmiye_takip/models/worker.dart';
import 'package:yevmiye_takip/providers/worker_provider.dart';
import 'package:yevmiye_takip/widgets/custom_button.dart';
import 'package:yevmiye_takip/providers/localization_provider.dart';

class AddWorkerScreen extends StatefulWidget {
  final Worker? worker;

  const AddWorkerScreen({Key? key, this.worker}) : super(key: key);

  @override
  State<AddWorkerScreen> createState() => _AddWorkerScreenState();
}

class _AddWorkerScreenState extends State<AddWorkerScreen> {
  final _formKey = GlobalKey<FormState>();
  late TextEditingController _nameController;
  late TextEditingController _phoneController;
  late TextEditingController _wageController;
  bool _isActive = true;

  bool get isEditMode => widget.worker != null;

  @override
  void initState() {
    super.initState();
    _nameController = TextEditingController(text: widget.worker?.name ?? '');
    _phoneController = TextEditingController(text: widget.worker?.phone ?? '');
    _wageController = TextEditingController(
      text: widget.worker != null ? widget.worker!.dailyWage.toInt().toString() : '',
    );
    _isActive = widget.worker?.isActive ?? true;
  }

  @override
  void dispose() {
    _nameController.dispose();
    _phoneController.dispose();
    _wageController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(isEditMode ? context.watch<LocalizationProvider>().translate('edit_worker') : context.watch<LocalizationProvider>().translate('add_worker')),
      ),
      body: SingleChildScrollView(
        child: Padding(
          padding: const EdgeInsets.all(16.0),
          child: Form(
            key: _formKey,
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                // İsim Alanı
                TextFormField(
                  controller: _nameController,
                  decoration: InputDecoration(
                    labelText: context.watch<LocalizationProvider>().translate('name'),
                    hintText: context.watch<LocalizationProvider>().translate('name_hint'),
                    prefixIcon: const Icon(Icons.person),
                  ),
                  textCapitalization: TextCapitalization.words,
                  style: const TextStyle(fontSize: 16),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return context.read<LocalizationProvider>().translate('name_error');
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Telefon Alanı
                TextFormField(
                  controller: _phoneController,
                  decoration: InputDecoration(
                    labelText: context.watch<LocalizationProvider>().translate('phone'),
                    hintText: context.watch<LocalizationProvider>().translate('phone_hint'),
                    prefixIcon: const Icon(Icons.phone),
                  ),
                  keyboardType: TextInputType.phone,
                  style: const TextStyle(fontSize: 16),
                ),
                const SizedBox(height: 16),

                // Günlük Ücret Alanı
                TextFormField(
                  controller: _wageController,
                  decoration: InputDecoration(
                    labelText: context.watch<LocalizationProvider>().translate('daily_wage'),
                    hintText: context.watch<LocalizationProvider>().translate('wage_hint'),
                    prefixIcon: const Icon(Icons.money),
                  ),
                  keyboardType: TextInputType.number,
                  style: const TextStyle(fontSize: 16),
                  validator: (value) {
                    if (value == null || value.trim().isEmpty) {
                      return context.read<LocalizationProvider>().translate('wage_error1');
                    }
                    if (double.tryParse(value) == null || double.parse(value) <= 0) {
                      return context.read<LocalizationProvider>().translate('wage_error2');
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 16),

                // Aktif/Pasif Durumu (Sadece düzenleme modunda)
                if (isEditMode) ...[
                  SwitchListTile(
                    title: Text(context.watch<LocalizationProvider>().translate('is_active_question')),
                    subtitle: Text(context.watch<LocalizationProvider>().translate('is_active_desc')),
                    value: _isActive,
                    activeColor: Theme.of(context).primaryColor,
                    onChanged: (val) {
                      setState(() {
                        _isActive = val;
                      });
                    },
                  ),
                  const SizedBox(height: 16),
                ],

                const SizedBox(height: 24),

                // Kaydet Butonu
                CustomButton(
                  text: isEditMode ? context.watch<LocalizationProvider>().translate('update') : context.watch<LocalizationProvider>().translate('save'),
                  icon: Icons.save,
                  onPressed: _saveForm,
                  variant: ButtonVariant.primary,
                ),
                const SizedBox(height: 12),

                // Silme Butonu (Sadece düzenleme modunda)
                if (isEditMode)
                  CustomButton(
                    text: context.watch<LocalizationProvider>().translate('delete_worker'),
                    icon: Icons.delete,
                    onPressed: _showDeleteConfirmDialog,
                    variant: ButtonVariant.danger,
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _saveForm() async {
    if (!_formKey.currentState!.validate()) return;

    final name = _nameController.text.trim();
    final phone = _phoneController.text.trim();
    final dailyWage = double.parse(_wageController.text);

    final workerProvider = Provider.of<WorkerProvider>(context, listen: false);
    final loc = context.read<LocalizationProvider>();
    final messenger = ScaffoldMessenger.of(context);

    final bool ok;
    final String successKey;
    if (isEditMode) {
      final updatedWorker = widget.worker!.copyWith(
        name: name,
        phone: phone.isNotEmpty ? phone : null,
        dailyWage: dailyWage,
        isActive: _isActive,
      );
      ok = await workerProvider.updateWorker(updatedWorker);
      successKey = 'worker_updated';
    } else {
      final newWorker = Worker(
        name: name,
        phone: phone.isNotEmpty ? phone : null,
        dailyWage: dailyWage,
      );
      ok = await workerProvider.addWorker(newWorker);
      successKey = 'worker_added';
    }

    if (!mounted) return;
    if (!ok) {
      messenger.showSnackBar(
        SnackBar(content: Text(loc.translate('operation_failed'))),
      );
      return;
    }

    messenger.showSnackBar(
      SnackBar(content: Text(loc.translate(successKey))),
    );
    Navigator.pop(context);
  }

  void _showDeleteConfirmDialog() {
    showDialog(
      context: context,
      builder: (dialogContext) {
        return AlertDialog(
          title: Text(context.read<LocalizationProvider>().translate('delete_worker')),
          content: Text(
            context.read<LocalizationProvider>().translate('delete_worker_confirm').replaceAll('{name}', widget.worker!.name),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(dialogContext),
              child: Text(context.read<LocalizationProvider>().translate('cancel')),
            ),
            ElevatedButton(
              onPressed: () async {
                final workerProvider =
                    Provider.of<WorkerProvider>(context, listen: false);
                final loc = context.read<LocalizationProvider>();
                final messenger = ScaffoldMessenger.of(context);
                final ok = await workerProvider.deleteWorker(widget.worker!.id!);
                if (!mounted) return;
                if (dialogContext.mounted) {
                  Navigator.pop(dialogContext); // Dialog kapat
                }
                if (!ok) {
                  messenger.showSnackBar(
                    SnackBar(content: Text(loc.translate('operation_failed'))),
                  );
                  return;
                }
                messenger.showSnackBar(
                  SnackBar(content: Text(loc.translate('worker_deleted'))),
                );
                Navigator.pop(context); // Ekranı kapat
              },
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFE74C3C)),
              child: Text(context.read<LocalizationProvider>().translate('yes_delete')),
            ),
          ],
        );
      },
    );
  }
}
