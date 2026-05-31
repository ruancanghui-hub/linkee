import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:get/get.dart';

import '../../../domain/models/chain.dart';
import '../../../domain/models/fragment.dart';
import '../../../domain/repositories/chain_repository.dart';
import '../../../domain/repositories/fragment_repository.dart';
import '../../../shared/constants/my_constants.dart';
import '../../../shared/utils/sp_utils.dart';

class LianjiSearchController extends GetxController {
  LianjiSearchController();

  final FragmentRepository _fragmentRepo = Get.find<FragmentRepository>();
  final ChainRepository _chainRepo = Get.find<ChainRepository>();

  final textController = TextEditingController();
  final focusNode = FocusNode();

  final isSearching = false.obs;
  final hasSearched = false.obs;
  final fragmentResults = <Fragment>[].obs;
  final chainResults = <Chain>[].obs;
  final recentQueries = <String>[].obs;

  static const _maxRecent = 8;

  @override
  void onInit() {
    super.onInit();
    _loadRecent();
  }

  @override
  void onClose() {
    textController.dispose();
    focusNode.dispose();
    super.onClose();
  }

  void _loadRecent() {
    final raw = SpUtils.getString(MyConstants.storageRecentSearches);
    if (raw == null || raw.isEmpty) return;
    try {
      final list = (jsonDecode(raw) as List).cast<String>();
      recentQueries.assignAll(list.take(_maxRecent));
    } catch (_) {}
  }

  void _saveRecent() {
    SpUtils.putString(
      MyConstants.storageRecentSearches,
      jsonEncode(recentQueries.take(_maxRecent).toList()),
    );
  }

  void rememberQuery(String keyword) {
    final q = keyword.trim();
    if (q.isEmpty) return;
    recentQueries.remove(q);
    recentQueries.insert(0, q);
    if (recentQueries.length > _maxRecent) {
      recentQueries.removeRange(_maxRecent, recentQueries.length);
    }
    _saveRecent();
  }

  void clearRecent() {
    recentQueries.clear();
    SpUtils.remove(MyConstants.storageRecentSearches);
  }

  Future<void> search([String? keyword]) async {
    final q = (keyword ?? textController.text).trim();
    if (q.isEmpty) {
      hasSearched.value = false;
      fragmentResults.clear();
      chainResults.clear();
      return;
    }

    isSearching.value = true;
    hasSearched.value = true;
    rememberQuery(q);

    try {
      final fragments = await _fragmentRepo.search(q);
      final chains = await _chainRepo.getAllChains();
      final lower = q.toLowerCase();
      final matchedChains = chains.where((c) {
        return c.title.toLowerCase().contains(lower) ||
            (c.description?.toLowerCase().contains(lower) ?? false);
      }).toList();

      fragmentResults.assignAll(fragments);
      chainResults.assignAll(matchedChains);
    } finally {
      isSearching.value = false;
    }
  }

  void applyQuery(String query) {
    textController.text = query;
    search(query);
    focusNode.requestFocus();
  }

  void clearQuery() {
    textController.clear();
    hasSearched.value = false;
    fragmentResults.clear();
    chainResults.clear();
  }
}
