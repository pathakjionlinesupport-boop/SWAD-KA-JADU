import 'package:flutter/material.dart';
import '../widgets/brand_identity.dart';
import 'admin_draft_manager_screen.dart';
import 'admin_gemini_matching_screen.dart';
import 'admin_service_matching_screen.dart';

class AdminSmartDraftBoxScreen extends StatelessWidget {
  const AdminSmartDraftBoxScreen({super.key});

  @override
  Widget build(BuildContext context) => DefaultTabController(
    length: 3,
    child: Scaffold(
      appBar: AppBar(
        title: Row(children: [
          BrandEmblem(size: 30), const SizedBox(width: 9),
          const Expanded(child: Text('SMART DRAFT BOX', maxLines: 1, overflow: TextOverflow.ellipsis)),
        ]),
        bottom: const TabBar(
          isScrollable: true,
          tabs: [
            Tab(icon: Icon(Icons.inbox_rounded), text: 'सामान्य + सरकारी'),
            Tab(icon: Icon(Icons.favorite_rounded), text: 'विवाह / सेवा'),
            Tab(icon: Icon(Icons.directions_car_rounded), text: 'गाड़ी / कमरा / Catering'),
          ],
        ),
      ),
      body: const TabBarView(
        children: [
          AdminDraftManagerScreen(embedded: true),
          AdminGeminiMatchingScreen(embedded: true),
          AdminServiceMatchingScreen(embedded: true),
        ],
      ),
    ),
  );
}
