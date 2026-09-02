import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:cloud_firestore/cloud_firestore.dart';
import '../providers/app_provider.dart';
import '../providers/data_provider.dart';
import '../translations/translations.dart';

class CampaignsPage extends StatelessWidget {
  const CampaignsPage({super.key});

  @override
  Widget build(BuildContext context) {
    final appProvider = Provider.of<AppProvider>(context);
    final dataProvider = Provider.of<DataProvider>(context, listen: false);
    final t = (String k) => AppTranslations.translate(k, appProvider.language);
    final shop = appProvider.shopInfo;

    return Scaffold(
      backgroundColor: const Color(0xFFF8F9FA),
      body: Padding(
        padding: const EdgeInsets.all(24.0),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                Row(
                  children: [
                    const Icon(Icons.campaign, color: Color(0xFF5D3EBC)),
                    const SizedBox(width: 8),
                    Text(
                      t('campaigns_title'),
                      style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 20),
                    ),
                  ],
                ),
                ElevatedButton.icon(
                  icon: const Icon(Icons.add, size: 18),
                  label: Text(t('campaigns_add')),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: const Color(0xFF5D3EBC),
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8)),
                    elevation: 0,
                  ),
                  onPressed: () => _showAddCampaignDialog(context, dataProvider, t),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              t('campaigns_desc'),
              style: TextStyle(color: Colors.grey.shade600, fontSize: 13),
            ),
            const SizedBox(height: 24),

            Expanded(
              child: StreamBuilder<QuerySnapshot>(
                stream: FirebaseFirestore.instance
                    .collection('Kampanyalar')
                    .where('shop_id', isEqualTo: shop?.mugutId)
                    .snapshots(),
                builder: (context, snapshot) {
                  if (snapshot.hasError) {
                    return Center(child: Text(t('error')));
                  }
                  if (snapshot.connectionState == ConnectionState.waiting) {
                    return const Center(child: CircularProgressIndicator());
                  }

                  final docs = snapshot.data?.docs ?? [];
                  if (docs.isEmpty) {
                    return Center(
                      child: Column(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.campaign_outlined, size: 48, color: Colors.grey.shade400),
                          const SizedBox(height: 16),
                          Text(t('campaigns_empty'), style: const TextStyle(color: Colors.grey)),
                        ],
                      ),
                    );
                  }

                  return ListView.builder(
                    itemCount: docs.length,
                    itemBuilder: (ctx, idx) {
                      final docId = docs[idx].id;
                      final data = docs[idx].data() as Map<String, dynamic>;
                      final title = data['title'] ?? t('campaigns_title');
                      final desc = data['description'] ?? '';
                      final bool isActive = data['isActive'] == true;

                      return Card(
                        margin: const EdgeInsets.only(bottom: 12),
                        elevation: 0,
                        color: Colors.white,
                        shape: RoundedRectangleBorder(
                          borderRadius: BorderRadius.circular(8),
                          side: BorderSide(color: Colors.grey.shade200),
                        ),
                        child: ListTile(
                          leading: CircleAvatar(
                            backgroundColor: isActive ? Colors.green.shade50 : Colors.grey.shade100,
                            child: Icon(
                              Icons.local_offer,
                              color: isActive ? Colors.green : Colors.grey,
                            ),
                          ),
                          title: Text(title, style: const TextStyle(fontWeight: FontWeight.bold)),
                          subtitle: Text(desc),
                          trailing: Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
                                decoration: BoxDecoration(
                                  color: isActive ? Colors.green.shade50 : Colors.red.shade50,
                                  borderRadius: BorderRadius.circular(4),
                                ),
                                child: Text(
                                  isActive ? t('campaigns_active') : t('campaigns_passive'),
                                  style: TextStyle(
                                    color: isActive ? Colors.green.shade800 : Colors.red.shade800,
                                    fontSize: 10,
                                    fontWeight: FontWeight.bold,
                                  ),
                                ),
                              ),
                              const SizedBox(width: 8),
                              Switch(
                                value: isActive,
                                activeColor: Colors.green,
                                onChanged: (val) async {
                                  try {
                                    await dataProvider.toggleCampaignStatus(docId, isActive);
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      const SnackBar(content: Text('Aksiýa ýagdaýy täzelendi. / Статус акции обновлен.')),
                                    );
                                  } catch (e) {
                                    ScaffoldMessenger.of(context).showSnackBar(
                                      SnackBar(content: Text('Hata: $e')),
                                    );
                                  }
                                },
                              ),
                              const SizedBox(width: 8),
                              IconButton(
                                icon: const Icon(Icons.delete_outline, color: Colors.red),
                                onPressed: () => _confirmDeleteCampaign(context, docId, title, dataProvider, t),
                              ),
                            ],
                          ),
                        ),
                      );
                    },
                  );
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _confirmDeleteCampaign(BuildContext context, String docId, String title, DataProvider dataProvider, Function(String) t) {
    showDialog(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(t('campaigns_delete')),
        content: Text(t('campaigns_delete_confirm').replaceAll('{name}', title)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: Text(t('menu_cancel')),
          ),
          TextButton(
            onPressed: () async {
              Navigator.pop(ctx);
              try {
                await dataProvider.deleteCampaign(docId);
                ScaffoldMessenger.of(context).showSnackBar(
                  const SnackBar(content: Text('Aksiýa üstünlikli pozuldy. / Акция успешно удалена.')),
                );
              } catch (e) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(content: Text('Hata: $e')),
                );
              }
            },
            child: Text(t('campaigns_delete'), style: const TextStyle(color: Colors.red)),
          ),
        ],
      ),
    );
  }

  void _showAddCampaignDialog(BuildContext context, DataProvider dataProvider, Function(String) t) {
    final titleController = TextEditingController();
    final descController = TextEditingController();
    final valueController = TextEditingController();
    final minAmountController = TextEditingController();
    final codeController = TextEditingController();
    String selectedType = 'percentage';

    showDialog(
      context: context,
      builder: (ctx) => StatefulBuilder(
        builder: (ctx, setDialogState) => AlertDialog(
          title: Text(t('campaigns_add')),
          content: Container(
            width: 450,
            padding: const EdgeInsets.symmetric(vertical: 8),
            child: SingleChildScrollView(
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  TextField(
                    controller: titleController,
                    decoration: const InputDecoration(labelText: 'Aksiýa sözbaşysy * / Заголовок акции *', border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: descController,
                    maxLines: 2,
                    decoration: const InputDecoration(labelText: 'Düşündiriş * / Описание *', border: OutlineInputBorder()),
                  ),
                  const SizedBox(height: 12),
                  DropdownButtonFormField<String>(
                    value: selectedType,
                    decoration: const InputDecoration(labelText: 'Aksiýa görnüşi * / Тип акции *', border: OutlineInputBorder()),
                    items: const [
                      DropdownMenuItem(value: 'percentage', child: Text('Göterimli arzanladyş (%) / Скидка в процентах (%)')),
                      DropdownMenuItem(value: 'fixed', child: Text('Bellenen möçberde arzanladyş (TMT) / Фиксированная скидка (TMT)')),
                    ],
                    onChanged: (val) {
                      if (val != null) {
                        setDialogState(() {
                          selectedType = val;
                        });
                      }
                    },
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: valueController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: InputDecoration(
                      labelText: selectedType == 'percentage' ? 'Arzanladyş göterimi (%) * / Процент скидки (%) *' : 'Arzanladyş möçberi (TMT) * / Сумма скидки (TMT) *',
                      border: const OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: minAmountController,
                    keyboardType: const TextInputType.numberWithOptions(decimal: true),
                    decoration: const InputDecoration(
                      labelText: 'Iň az sebet möçberi (TMT) * / Минимальная сумма заказа (TMT) *',
                      border: OutlineInputBorder(),
                    ),
                  ),
                  const SizedBox(height: 12),
                  TextField(
                    controller: codeController,
                    decoration: const InputDecoration(
                      labelText: 'Aksiýa kody (Hökman däl) / Код акции (Необязательно)',
                      hintText: 'Meselem: KUPON20 / Пример: KUPON20',
                      border: OutlineInputBorder(),
                    ),
                  ),
                ],
              ),
            ),
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.pop(ctx),
              child: const Text('Bes et / Отмена'),
            ),
            ElevatedButton(
              style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF5D3EBC), foregroundColor: Colors.white),
              onPressed: () async {
                final title = titleController.text.trim();
                final desc = descController.text.trim();
                final value = double.tryParse(valueController.text) ?? 0.0;
                final minAmount = double.tryParse(minAmountController.text) ?? 0.0;
                final code = codeController.text.trim();

                if (title.isEmpty || desc.isEmpty || value <= 0.0 || minAmount < 0.0) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Ähli hökmany meýdanlary (*) dolduryň. / Пожалуйста, заполните все обязательные поля (*).')),
                  );
                  return;
                }

                if (selectedType == 'percentage' && value > 100) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Göterimli arzanladyş 100-den uly bolup bilmez. / Процент скидки не может быть больше 100.')),
                  );
                  return;
                }

                Navigator.pop(ctx);

                try {
                  await dataProvider.addCampaign(
                    title: title,
                    description: desc,
                    type: selectedType,
                    value: value,
                    minAmount: minAmount,
                    code: code,
                  );
                  ScaffoldMessenger.of(context).showSnackBar(
                    const SnackBar(content: Text('Aksiýa üstünlikli goşuldy. / Акция успешно добавлена.')),
                  );
                } catch (e) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text('Säwlik: $e / Ошибка: $e')),
                  );
                }
              },
              child: const Text('Ýatda sakla / Сохранить'),
            ),
          ],
        ),
      ),
    );
  }
}
