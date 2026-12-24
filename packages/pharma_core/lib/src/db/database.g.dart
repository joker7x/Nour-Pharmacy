// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'database.dart';

// ignore_for_file: type=lint
class $ItemsTable extends Items with TableInfo<$ItemsTable, ItemRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ItemsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _itemCodeMeta =
      const VerificationMeta('itemCode');
  @override
  late final GeneratedColumn<String> itemCode = GeneratedColumn<String>(
      'item_code', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
      'name', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _commercialNameMeta =
      const VerificationMeta('commercialName');
  @override
  late final GeneratedColumn<String> commercialName = GeneratedColumn<String>(
      'commercial_name', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _catalogIdMeta =
      const VerificationMeta('catalogId');
  @override
  late final GeneratedColumn<int> catalogId = GeneratedColumn<int>(
      'catalog_id', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _partsMeta = const VerificationMeta('parts');
  @override
  late final GeneratedColumn<int> parts = GeneratedColumn<int>(
      'parts', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(1));
  @override
  late final GeneratedColumnWithTypeConverter<Money, int> salesPrice =
      GeneratedColumn<int>('sales_price', aliasedName, false,
              type: DriftSqlType.int, requiredDuringInsert: true)
          .withConverter<Money>($ItemsTable.$convertersalesPrice);
  @override
  late final GeneratedColumnWithTypeConverter<Money, int> costPrice =
      GeneratedColumn<int>('cost_price', aliasedName, false,
              type: DriftSqlType.int, requiredDuringInsert: true)
          .withConverter<Money>($ItemsTable.$convertercostPrice);
  static const VerificationMeta _stockPacksMeta =
      const VerificationMeta('stockPacks');
  @override
  late final GeneratedColumn<int> stockPacks = GeneratedColumn<int>(
      'stock_packs', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _stockUnitsMeta =
      const VerificationMeta('stockUnits');
  @override
  late final GeneratedColumn<int> stockUnits = GeneratedColumn<int>(
      'stock_units', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _minStockAlertMeta =
      const VerificationMeta('minStockAlert');
  @override
  late final GeneratedColumn<int> minStockAlert = GeneratedColumn<int>(
      'min_stock_alert', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(10));
  static const VerificationMeta _expiryDateMeta =
      const VerificationMeta('expiryDate');
  @override
  late final GeneratedColumn<String> expiryDate = GeneratedColumn<String>(
      'expiry_date', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _shelfLocationMeta =
      const VerificationMeta('shelfLocation');
  @override
  late final GeneratedColumn<String> shelfLocation = GeneratedColumn<String>(
      'shelf_location', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _activeSubstanceMeta =
      const VerificationMeta('activeSubstance');
  @override
  late final GeneratedColumn<String> activeSubstance = GeneratedColumn<String>(
      'active_substance', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _barcodeMeta =
      const VerificationMeta('barcode');
  @override
  late final GeneratedColumn<String> barcode = GeneratedColumn<String>(
      'barcode', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _barcodesMeta =
      const VerificationMeta('barcodes');
  @override
  late final GeneratedColumn<String> barcodes = GeneratedColumn<String>(
      'barcodes', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _nameArMeta = const VerificationMeta('nameAr');
  @override
  late final GeneratedColumn<String> nameAr = GeneratedColumn<String>(
      'name_ar', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _englishNameMeta =
      const VerificationMeta('englishName');
  @override
  late final GeneratedColumn<String> englishName = GeneratedColumn<String>(
      'english_name', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _companyMeta =
      const VerificationMeta('company');
  @override
  late final GeneratedColumn<String> company = GeneratedColumn<String>(
      'company', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _matchStateMeta =
      const VerificationMeta('matchState');
  @override
  late final GeneratedColumn<String> matchState = GeneratedColumn<String>(
      'match_state', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _categoryMeta =
      const VerificationMeta('category');
  @override
  late final GeneratedColumn<String> category = GeneratedColumn<String>(
      'category', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _formMeta = const VerificationMeta('form');
  @override
  late final GeneratedColumn<String> form = GeneratedColumn<String>(
      'form', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<String> updatedAt = GeneratedColumn<String>(
      'updated_at', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _hiddenMeta = const VerificationMeta('hidden');
  @override
  late final GeneratedColumn<bool> hidden = GeneratedColumn<bool>(
      'hidden', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("hidden" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _revMeta = const VerificationMeta('rev');
  @override
  late final GeneratedColumn<int> rev = GeneratedColumn<int>(
      'rev', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(1));
  @override
  List<GeneratedColumn> get $columns => [
        id,
        itemCode,
        name,
        commercialName,
        catalogId,
        parts,
        salesPrice,
        costPrice,
        stockPacks,
        stockUnits,
        minStockAlert,
        expiryDate,
        shelfLocation,
        activeSubstance,
        barcode,
        barcodes,
        nameAr,
        englishName,
        company,
        matchState,
        category,
        form,
        updatedAt,
        hidden,
        rev
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'items';
  @override
  VerificationContext validateIntegrity(Insertable<ItemRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('item_code')) {
      context.handle(_itemCodeMeta,
          itemCode.isAcceptableOrUnknown(data['item_code']!, _itemCodeMeta));
    } else if (isInserting) {
      context.missing(_itemCodeMeta);
    }
    if (data.containsKey('name')) {
      context.handle(
          _nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('commercial_name')) {
      context.handle(
          _commercialNameMeta,
          commercialName.isAcceptableOrUnknown(
              data['commercial_name']!, _commercialNameMeta));
    }
    if (data.containsKey('catalog_id')) {
      context.handle(_catalogIdMeta,
          catalogId.isAcceptableOrUnknown(data['catalog_id']!, _catalogIdMeta));
    }
    if (data.containsKey('parts')) {
      context.handle(
          _partsMeta, parts.isAcceptableOrUnknown(data['parts']!, _partsMeta));
    }
    if (data.containsKey('stock_packs')) {
      context.handle(
          _stockPacksMeta,
          stockPacks.isAcceptableOrUnknown(
              data['stock_packs']!, _stockPacksMeta));
    }
    if (data.containsKey('stock_units')) {
      context.handle(
          _stockUnitsMeta,
          stockUnits.isAcceptableOrUnknown(
              data['stock_units']!, _stockUnitsMeta));
    }
    if (data.containsKey('min_stock_alert')) {
      context.handle(
          _minStockAlertMeta,
          minStockAlert.isAcceptableOrUnknown(
              data['min_stock_alert']!, _minStockAlertMeta));
    }
    if (data.containsKey('expiry_date')) {
      context.handle(
          _expiryDateMeta,
          expiryDate.isAcceptableOrUnknown(
              data['expiry_date']!, _expiryDateMeta));
    }
    if (data.containsKey('shelf_location')) {
      context.handle(
          _shelfLocationMeta,
          shelfLocation.isAcceptableOrUnknown(
              data['shelf_location']!, _shelfLocationMeta));
    }
    if (data.containsKey('active_substance')) {
      context.handle(
          _activeSubstanceMeta,
          activeSubstance.isAcceptableOrUnknown(
              data['active_substance']!, _activeSubstanceMeta));
    }
    if (data.containsKey('barcode')) {
      context.handle(_barcodeMeta,
          barcode.isAcceptableOrUnknown(data['barcode']!, _barcodeMeta));
    }
    if (data.containsKey('barcodes')) {
      context.handle(_barcodesMeta,
          barcodes.isAcceptableOrUnknown(data['barcodes']!, _barcodesMeta));
    }
    if (data.containsKey('name_ar')) {
      context.handle(_nameArMeta,
          nameAr.isAcceptableOrUnknown(data['name_ar']!, _nameArMeta));
    }
    if (data.containsKey('english_name')) {
      context.handle(
          _englishNameMeta,
          englishName.isAcceptableOrUnknown(
              data['english_name']!, _englishNameMeta));
    }
    if (data.containsKey('company')) {
      context.handle(_companyMeta,
          company.isAcceptableOrUnknown(data['company']!, _companyMeta));
    }
    if (data.containsKey('match_state')) {
      context.handle(
          _matchStateMeta,
          matchState.isAcceptableOrUnknown(
              data['match_state']!, _matchStateMeta));
    }
    if (data.containsKey('category')) {
      context.handle(_categoryMeta,
          category.isAcceptableOrUnknown(data['category']!, _categoryMeta));
    }
    if (data.containsKey('form')) {
      context.handle(
          _formMeta, form.isAcceptableOrUnknown(data['form']!, _formMeta));
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    }
    if (data.containsKey('hidden')) {
      context.handle(_hiddenMeta,
          hidden.isAcceptableOrUnknown(data['hidden']!, _hiddenMeta));
    }
    if (data.containsKey('rev')) {
      context.handle(
          _revMeta, rev.isAcceptableOrUnknown(data['rev']!, _revMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ItemRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ItemRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      itemCode: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}item_code'])!,
      name: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      commercialName: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}commercial_name']),
      catalogId: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}catalog_id']),
      parts: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}parts'])!,
      salesPrice: $ItemsTable.$convertersalesPrice.fromSql(attachedDatabase
          .typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}sales_price'])!),
      costPrice: $ItemsTable.$convertercostPrice.fromSql(attachedDatabase
          .typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}cost_price'])!),
      stockPacks: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}stock_packs'])!,
      stockUnits: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}stock_units'])!,
      minStockAlert: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}min_stock_alert'])!,
      expiryDate: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}expiry_date']),
      shelfLocation: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}shelf_location']),
      activeSubstance: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}active_substance']),
      barcode: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}barcode']),
      barcodes: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}barcodes']),
      nameAr: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}name_ar']),
      englishName: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}english_name']),
      company: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}company']),
      matchState: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}match_state']),
      category: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}category']),
      form: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}form']),
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}updated_at']),
      hidden: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}hidden'])!,
      rev: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}rev'])!,
    );
  }

  @override
  $ItemsTable createAlias(String alias) {
    return $ItemsTable(attachedDatabase, alias);
  }

  static TypeConverter<Money, int> $convertersalesPrice =
      const MoneyConverter();
  static TypeConverter<Money, int> $convertercostPrice = const MoneyConverter();
}

class ItemRow extends DataClass implements Insertable<ItemRow> {
  final int id;
  final String itemCode;
  final String name;
  final String? commercialName;
  final int? catalogId;
  final int parts;
  final Money salesPrice;
  final Money costPrice;
  final int stockPacks;
  final int stockUnits;
  final int minStockAlert;
  final String? expiryDate;
  final String? shelfLocation;
  final String? activeSubstance;

  /// The barcode on the box. Null when the item has none, which is a real
  /// state and not a missing value to be filled in.
  final String? barcode;

  /// Every barcode on the box, semicolon separated: the catalog carries up to
  /// eight for one item and every one of them has to scan to it.
  final String? barcodes;

  /// The Arabic name, when the catalog has one.
  final String? nameAr;
  final String? englishName;
  final String? company;

  /// How the row was matched to the shop's own list, in the list's own words.
  final String? matchState;
  final String? category;
  final String? form;
  final String? updatedAt;
  final bool hidden;
  final int rev;
  const ItemRow(
      {required this.id,
      required this.itemCode,
      required this.name,
      this.commercialName,
      this.catalogId,
      required this.parts,
      required this.salesPrice,
      required this.costPrice,
      required this.stockPacks,
      required this.stockUnits,
      required this.minStockAlert,
      this.expiryDate,
      this.shelfLocation,
      this.activeSubstance,
      this.barcode,
      this.barcodes,
      this.nameAr,
      this.englishName,
      this.company,
      this.matchState,
      this.category,
      this.form,
      this.updatedAt,
      required this.hidden,
      required this.rev});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['item_code'] = Variable<String>(itemCode);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || commercialName != null) {
      map['commercial_name'] = Variable<String>(commercialName);
    }
    if (!nullToAbsent || catalogId != null) {
      map['catalog_id'] = Variable<int>(catalogId);
    }
    map['parts'] = Variable<int>(parts);
    {
      map['sales_price'] =
          Variable<int>($ItemsTable.$convertersalesPrice.toSql(salesPrice));
    }
    {
      map['cost_price'] =
          Variable<int>($ItemsTable.$convertercostPrice.toSql(costPrice));
    }
    map['stock_packs'] = Variable<int>(stockPacks);
    map['stock_units'] = Variable<int>(stockUnits);
    map['min_stock_alert'] = Variable<int>(minStockAlert);
    if (!nullToAbsent || expiryDate != null) {
      map['expiry_date'] = Variable<String>(expiryDate);
    }
    if (!nullToAbsent || shelfLocation != null) {
      map['shelf_location'] = Variable<String>(shelfLocation);
    }
    if (!nullToAbsent || activeSubstance != null) {
      map['active_substance'] = Variable<String>(activeSubstance);
    }
    if (!nullToAbsent || barcode != null) {
      map['barcode'] = Variable<String>(barcode);
    }
    if (!nullToAbsent || barcodes != null) {
      map['barcodes'] = Variable<String>(barcodes);
    }
    if (!nullToAbsent || nameAr != null) {
      map['name_ar'] = Variable<String>(nameAr);
    }
    if (!nullToAbsent || englishName != null) {
      map['english_name'] = Variable<String>(englishName);
    }
    if (!nullToAbsent || company != null) {
      map['company'] = Variable<String>(company);
    }
    if (!nullToAbsent || matchState != null) {
      map['match_state'] = Variable<String>(matchState);
    }
    if (!nullToAbsent || category != null) {
      map['category'] = Variable<String>(category);
    }
    if (!nullToAbsent || form != null) {
      map['form'] = Variable<String>(form);
    }
    if (!nullToAbsent || updatedAt != null) {
      map['updated_at'] = Variable<String>(updatedAt);
    }
    map['hidden'] = Variable<bool>(hidden);
    map['rev'] = Variable<int>(rev);
    return map;
  }

  ItemsCompanion toCompanion(bool nullToAbsent) {
    return ItemsCompanion(
      id: Value(id),
      itemCode: Value(itemCode),
      name: Value(name),
      commercialName: commercialName == null && nullToAbsent
          ? const Value.absent()
          : Value(commercialName),
      catalogId: catalogId == null && nullToAbsent
          ? const Value.absent()
          : Value(catalogId),
      parts: Value(parts),
      salesPrice: Value(salesPrice),
      costPrice: Value(costPrice),
      stockPacks: Value(stockPacks),
      stockUnits: Value(stockUnits),
      minStockAlert: Value(minStockAlert),
      expiryDate: expiryDate == null && nullToAbsent
          ? const Value.absent()
          : Value(expiryDate),
      shelfLocation: shelfLocation == null && nullToAbsent
          ? const Value.absent()
          : Value(shelfLocation),
      activeSubstance: activeSubstance == null && nullToAbsent
          ? const Value.absent()
          : Value(activeSubstance),
      barcode: barcode == null && nullToAbsent
          ? const Value.absent()
          : Value(barcode),
      barcodes: barcodes == null && nullToAbsent
          ? const Value.absent()
          : Value(barcodes),
      nameAr:
          nameAr == null && nullToAbsent ? const Value.absent() : Value(nameAr),
      englishName: englishName == null && nullToAbsent
          ? const Value.absent()
          : Value(englishName),
      company: company == null && nullToAbsent
          ? const Value.absent()
          : Value(company),
      matchState: matchState == null && nullToAbsent
          ? const Value.absent()
          : Value(matchState),
      category: category == null && nullToAbsent
          ? const Value.absent()
          : Value(category),
      form: form == null && nullToAbsent ? const Value.absent() : Value(form),
      updatedAt: updatedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(updatedAt),
      hidden: Value(hidden),
      rev: Value(rev),
    );
  }

  factory ItemRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ItemRow(
      id: serializer.fromJson<int>(json['id']),
      itemCode: serializer.fromJson<String>(json['itemCode']),
      name: serializer.fromJson<String>(json['name']),
      commercialName: serializer.fromJson<String?>(json['commercialName']),
      catalogId: serializer.fromJson<int?>(json['catalogId']),
      parts: serializer.fromJson<int>(json['parts']),
      salesPrice: serializer.fromJson<Money>(json['salesPrice']),
      costPrice: serializer.fromJson<Money>(json['costPrice']),
      stockPacks: serializer.fromJson<int>(json['stockPacks']),
      stockUnits: serializer.fromJson<int>(json['stockUnits']),
      minStockAlert: serializer.fromJson<int>(json['minStockAlert']),
      expiryDate: serializer.fromJson<String?>(json['expiryDate']),
      shelfLocation: serializer.fromJson<String?>(json['shelfLocation']),
      activeSubstance: serializer.fromJson<String?>(json['activeSubstance']),
      barcode: serializer.fromJson<String?>(json['barcode']),
      barcodes: serializer.fromJson<String?>(json['barcodes']),
      nameAr: serializer.fromJson<String?>(json['nameAr']),
      englishName: serializer.fromJson<String?>(json['englishName']),
      company: serializer.fromJson<String?>(json['company']),
      matchState: serializer.fromJson<String?>(json['matchState']),
      category: serializer.fromJson<String?>(json['category']),
      form: serializer.fromJson<String?>(json['form']),
      updatedAt: serializer.fromJson<String?>(json['updatedAt']),
      hidden: serializer.fromJson<bool>(json['hidden']),
      rev: serializer.fromJson<int>(json['rev']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'itemCode': serializer.toJson<String>(itemCode),
      'name': serializer.toJson<String>(name),
      'commercialName': serializer.toJson<String?>(commercialName),
      'catalogId': serializer.toJson<int?>(catalogId),
      'parts': serializer.toJson<int>(parts),
      'salesPrice': serializer.toJson<Money>(salesPrice),
      'costPrice': serializer.toJson<Money>(costPrice),
      'stockPacks': serializer.toJson<int>(stockPacks),
      'stockUnits': serializer.toJson<int>(stockUnits),
      'minStockAlert': serializer.toJson<int>(minStockAlert),
      'expiryDate': serializer.toJson<String?>(expiryDate),
      'shelfLocation': serializer.toJson<String?>(shelfLocation),
      'activeSubstance': serializer.toJson<String?>(activeSubstance),
      'barcode': serializer.toJson<String?>(barcode),
      'barcodes': serializer.toJson<String?>(barcodes),
      'nameAr': serializer.toJson<String?>(nameAr),
      'englishName': serializer.toJson<String?>(englishName),
      'company': serializer.toJson<String?>(company),
      'matchState': serializer.toJson<String?>(matchState),
      'category': serializer.toJson<String?>(category),
      'form': serializer.toJson<String?>(form),
      'updatedAt': serializer.toJson<String?>(updatedAt),
      'hidden': serializer.toJson<bool>(hidden),
      'rev': serializer.toJson<int>(rev),
    };
  }

  ItemRow copyWith(
          {int? id,
          String? itemCode,
          String? name,
          Value<String?> commercialName = const Value.absent(),
          Value<int?> catalogId = const Value.absent(),
          int? parts,
          Money? salesPrice,
          Money? costPrice,
          int? stockPacks,
          int? stockUnits,
          int? minStockAlert,
          Value<String?> expiryDate = const Value.absent(),
          Value<String?> shelfLocation = const Value.absent(),
          Value<String?> activeSubstance = const Value.absent(),
          Value<String?> barcode = const Value.absent(),
          Value<String?> barcodes = const Value.absent(),
          Value<String?> nameAr = const Value.absent(),
          Value<String?> englishName = const Value.absent(),
          Value<String?> company = const Value.absent(),
          Value<String?> matchState = const Value.absent(),
          Value<String?> category = const Value.absent(),
          Value<String?> form = const Value.absent(),
          Value<String?> updatedAt = const Value.absent(),
          bool? hidden,
          int? rev}) =>
      ItemRow(
        id: id ?? this.id,
        itemCode: itemCode ?? this.itemCode,
        name: name ?? this.name,
        commercialName:
            commercialName.present ? commercialName.value : this.commercialName,
        catalogId: catalogId.present ? catalogId.value : this.catalogId,
        parts: parts ?? this.parts,
        salesPrice: salesPrice ?? this.salesPrice,
        costPrice: costPrice ?? this.costPrice,
        stockPacks: stockPacks ?? this.stockPacks,
        stockUnits: stockUnits ?? this.stockUnits,
        minStockAlert: minStockAlert ?? this.minStockAlert,
        expiryDate: expiryDate.present ? expiryDate.value : this.expiryDate,
        shelfLocation:
            shelfLocation.present ? shelfLocation.value : this.shelfLocation,
        activeSubstance: activeSubstance.present
            ? activeSubstance.value
            : this.activeSubstance,
        barcode: barcode.present ? barcode.value : this.barcode,
        barcodes: barcodes.present ? barcodes.value : this.barcodes,
        nameAr: nameAr.present ? nameAr.value : this.nameAr,
        englishName: englishName.present ? englishName.value : this.englishName,
        company: company.present ? company.value : this.company,
        matchState: matchState.present ? matchState.value : this.matchState,
        category: category.present ? category.value : this.category,
        form: form.present ? form.value : this.form,
        updatedAt: updatedAt.present ? updatedAt.value : this.updatedAt,
        hidden: hidden ?? this.hidden,
        rev: rev ?? this.rev,
      );
  ItemRow copyWithCompanion(ItemsCompanion data) {
    return ItemRow(
      id: data.id.present ? data.id.value : this.id,
      itemCode: data.itemCode.present ? data.itemCode.value : this.itemCode,
      name: data.name.present ? data.name.value : this.name,
      commercialName: data.commercialName.present
          ? data.commercialName.value
          : this.commercialName,
      catalogId: data.catalogId.present ? data.catalogId.value : this.catalogId,
      parts: data.parts.present ? data.parts.value : this.parts,
      salesPrice:
          data.salesPrice.present ? data.salesPrice.value : this.salesPrice,
      costPrice: data.costPrice.present ? data.costPrice.value : this.costPrice,
      stockPacks:
          data.stockPacks.present ? data.stockPacks.value : this.stockPacks,
      stockUnits:
          data.stockUnits.present ? data.stockUnits.value : this.stockUnits,
      minStockAlert: data.minStockAlert.present
          ? data.minStockAlert.value
          : this.minStockAlert,
      expiryDate:
          data.expiryDate.present ? data.expiryDate.value : this.expiryDate,
      shelfLocation: data.shelfLocation.present
          ? data.shelfLocation.value
          : this.shelfLocation,
      activeSubstance: data.activeSubstance.present
          ? data.activeSubstance.value
          : this.activeSubstance,
      barcode: data.barcode.present ? data.barcode.value : this.barcode,
      barcodes: data.barcodes.present ? data.barcodes.value : this.barcodes,
      nameAr: data.nameAr.present ? data.nameAr.value : this.nameAr,
      englishName:
          data.englishName.present ? data.englishName.value : this.englishName,
      company: data.company.present ? data.company.value : this.company,
      matchState:
          data.matchState.present ? data.matchState.value : this.matchState,
      category: data.category.present ? data.category.value : this.category,
      form: data.form.present ? data.form.value : this.form,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      hidden: data.hidden.present ? data.hidden.value : this.hidden,
      rev: data.rev.present ? data.rev.value : this.rev,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ItemRow(')
          ..write('id: $id, ')
          ..write('itemCode: $itemCode, ')
          ..write('name: $name, ')
          ..write('commercialName: $commercialName, ')
          ..write('catalogId: $catalogId, ')
          ..write('parts: $parts, ')
          ..write('salesPrice: $salesPrice, ')
          ..write('costPrice: $costPrice, ')
          ..write('stockPacks: $stockPacks, ')
          ..write('stockUnits: $stockUnits, ')
          ..write('minStockAlert: $minStockAlert, ')
          ..write('expiryDate: $expiryDate, ')
          ..write('shelfLocation: $shelfLocation, ')
          ..write('activeSubstance: $activeSubstance, ')
          ..write('barcode: $barcode, ')
          ..write('barcodes: $barcodes, ')
          ..write('nameAr: $nameAr, ')
          ..write('englishName: $englishName, ')
          ..write('company: $company, ')
          ..write('matchState: $matchState, ')
          ..write('category: $category, ')
          ..write('form: $form, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('hidden: $hidden, ')
          ..write('rev: $rev')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
        id,
        itemCode,
        name,
        commercialName,
        catalogId,
        parts,
        salesPrice,
        costPrice,
        stockPacks,
        stockUnits,
        minStockAlert,
        expiryDate,
        shelfLocation,
        activeSubstance,
        barcode,
        barcodes,
        nameAr,
        englishName,
        company,
        matchState,
        category,
        form,
        updatedAt,
        hidden,
        rev
      ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ItemRow &&
          other.id == this.id &&
          other.itemCode == this.itemCode &&
          other.name == this.name &&
          other.commercialName == this.commercialName &&
          other.catalogId == this.catalogId &&
          other.parts == this.parts &&
          other.salesPrice == this.salesPrice &&
          other.costPrice == this.costPrice &&
          other.stockPacks == this.stockPacks &&
          other.stockUnits == this.stockUnits &&
          other.minStockAlert == this.minStockAlert &&
          other.expiryDate == this.expiryDate &&
          other.shelfLocation == this.shelfLocation &&
          other.activeSubstance == this.activeSubstance &&
          other.barcode == this.barcode &&
          other.barcodes == this.barcodes &&
          other.nameAr == this.nameAr &&
          other.englishName == this.englishName &&
          other.company == this.company &&
          other.matchState == this.matchState &&
          other.category == this.category &&
          other.form == this.form &&
          other.updatedAt == this.updatedAt &&
          other.hidden == this.hidden &&
          other.rev == this.rev);
}

class ItemsCompanion extends UpdateCompanion<ItemRow> {
  final Value<int> id;
  final Value<String> itemCode;
  final Value<String> name;
  final Value<String?> commercialName;
  final Value<int?> catalogId;
  final Value<int> parts;
  final Value<Money> salesPrice;
  final Value<Money> costPrice;
  final Value<int> stockPacks;
  final Value<int> stockUnits;
  final Value<int> minStockAlert;
  final Value<String?> expiryDate;
  final Value<String?> shelfLocation;
  final Value<String?> activeSubstance;
  final Value<String?> barcode;
  final Value<String?> barcodes;
  final Value<String?> nameAr;
  final Value<String?> englishName;
  final Value<String?> company;
  final Value<String?> matchState;
  final Value<String?> category;
  final Value<String?> form;
  final Value<String?> updatedAt;
  final Value<bool> hidden;
  final Value<int> rev;
  const ItemsCompanion({
    this.id = const Value.absent(),
    this.itemCode = const Value.absent(),
    this.name = const Value.absent(),
    this.commercialName = const Value.absent(),
    this.catalogId = const Value.absent(),
    this.parts = const Value.absent(),
    this.salesPrice = const Value.absent(),
    this.costPrice = const Value.absent(),
    this.stockPacks = const Value.absent(),
    this.stockUnits = const Value.absent(),
    this.minStockAlert = const Value.absent(),
    this.expiryDate = const Value.absent(),
    this.shelfLocation = const Value.absent(),
    this.activeSubstance = const Value.absent(),
    this.barcode = const Value.absent(),
    this.barcodes = const Value.absent(),
    this.nameAr = const Value.absent(),
    this.englishName = const Value.absent(),
    this.company = const Value.absent(),
    this.matchState = const Value.absent(),
    this.category = const Value.absent(),
    this.form = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.hidden = const Value.absent(),
    this.rev = const Value.absent(),
  });
  ItemsCompanion.insert({
    this.id = const Value.absent(),
    required String itemCode,
    required String name,
    this.commercialName = const Value.absent(),
    this.catalogId = const Value.absent(),
    this.parts = const Value.absent(),
    required Money salesPrice,
    required Money costPrice,
    this.stockPacks = const Value.absent(),
    this.stockUnits = const Value.absent(),
    this.minStockAlert = const Value.absent(),
    this.expiryDate = const Value.absent(),
    this.shelfLocation = const Value.absent(),
    this.activeSubstance = const Value.absent(),
    this.barcode = const Value.absent(),
    this.barcodes = const Value.absent(),
    this.nameAr = const Value.absent(),
    this.englishName = const Value.absent(),
    this.company = const Value.absent(),
    this.matchState = const Value.absent(),
    this.category = const Value.absent(),
    this.form = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.hidden = const Value.absent(),
    this.rev = const Value.absent(),
  })  : itemCode = Value(itemCode),
        name = Value(name),
        salesPrice = Value(salesPrice),
        costPrice = Value(costPrice);
  static Insertable<ItemRow> custom({
    Expression<int>? id,
    Expression<String>? itemCode,
    Expression<String>? name,
    Expression<String>? commercialName,
    Expression<int>? catalogId,
    Expression<int>? parts,
    Expression<int>? salesPrice,
    Expression<int>? costPrice,
    Expression<int>? stockPacks,
    Expression<int>? stockUnits,
    Expression<int>? minStockAlert,
    Expression<String>? expiryDate,
    Expression<String>? shelfLocation,
    Expression<String>? activeSubstance,
    Expression<String>? barcode,
    Expression<String>? barcodes,
    Expression<String>? nameAr,
    Expression<String>? englishName,
    Expression<String>? company,
    Expression<String>? matchState,
    Expression<String>? category,
    Expression<String>? form,
    Expression<String>? updatedAt,
    Expression<bool>? hidden,
    Expression<int>? rev,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (itemCode != null) 'item_code': itemCode,
      if (name != null) 'name': name,
      if (commercialName != null) 'commercial_name': commercialName,
      if (catalogId != null) 'catalog_id': catalogId,
      if (parts != null) 'parts': parts,
      if (salesPrice != null) 'sales_price': salesPrice,
      if (costPrice != null) 'cost_price': costPrice,
      if (stockPacks != null) 'stock_packs': stockPacks,
      if (stockUnits != null) 'stock_units': stockUnits,
      if (minStockAlert != null) 'min_stock_alert': minStockAlert,
      if (expiryDate != null) 'expiry_date': expiryDate,
      if (shelfLocation != null) 'shelf_location': shelfLocation,
      if (activeSubstance != null) 'active_substance': activeSubstance,
      if (barcode != null) 'barcode': barcode,
      if (barcodes != null) 'barcodes': barcodes,
      if (nameAr != null) 'name_ar': nameAr,
      if (englishName != null) 'english_name': englishName,
      if (company != null) 'company': company,
      if (matchState != null) 'match_state': matchState,
      if (category != null) 'category': category,
      if (form != null) 'form': form,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (hidden != null) 'hidden': hidden,
      if (rev != null) 'rev': rev,
    });
  }

  ItemsCompanion copyWith(
      {Value<int>? id,
      Value<String>? itemCode,
      Value<String>? name,
      Value<String?>? commercialName,
      Value<int?>? catalogId,
      Value<int>? parts,
      Value<Money>? salesPrice,
      Value<Money>? costPrice,
      Value<int>? stockPacks,
      Value<int>? stockUnits,
      Value<int>? minStockAlert,
      Value<String?>? expiryDate,
      Value<String?>? shelfLocation,
      Value<String?>? activeSubstance,
      Value<String?>? barcode,
      Value<String?>? barcodes,
      Value<String?>? nameAr,
      Value<String?>? englishName,
      Value<String?>? company,
      Value<String?>? matchState,
      Value<String?>? category,
      Value<String?>? form,
      Value<String?>? updatedAt,
      Value<bool>? hidden,
      Value<int>? rev}) {
    return ItemsCompanion(
      id: id ?? this.id,
      itemCode: itemCode ?? this.itemCode,
      name: name ?? this.name,
      commercialName: commercialName ?? this.commercialName,
      catalogId: catalogId ?? this.catalogId,
      parts: parts ?? this.parts,
      salesPrice: salesPrice ?? this.salesPrice,
      costPrice: costPrice ?? this.costPrice,
      stockPacks: stockPacks ?? this.stockPacks,
      stockUnits: stockUnits ?? this.stockUnits,
      minStockAlert: minStockAlert ?? this.minStockAlert,
      expiryDate: expiryDate ?? this.expiryDate,
      shelfLocation: shelfLocation ?? this.shelfLocation,
      activeSubstance: activeSubstance ?? this.activeSubstance,
      barcode: barcode ?? this.barcode,
      barcodes: barcodes ?? this.barcodes,
      nameAr: nameAr ?? this.nameAr,
      englishName: englishName ?? this.englishName,
      company: company ?? this.company,
      matchState: matchState ?? this.matchState,
      category: category ?? this.category,
      form: form ?? this.form,
      updatedAt: updatedAt ?? this.updatedAt,
      hidden: hidden ?? this.hidden,
      rev: rev ?? this.rev,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (itemCode.present) {
      map['item_code'] = Variable<String>(itemCode.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (commercialName.present) {
      map['commercial_name'] = Variable<String>(commercialName.value);
    }
    if (catalogId.present) {
      map['catalog_id'] = Variable<int>(catalogId.value);
    }
    if (parts.present) {
      map['parts'] = Variable<int>(parts.value);
    }
    if (salesPrice.present) {
      map['sales_price'] = Variable<int>(
          $ItemsTable.$convertersalesPrice.toSql(salesPrice.value));
    }
    if (costPrice.present) {
      map['cost_price'] =
          Variable<int>($ItemsTable.$convertercostPrice.toSql(costPrice.value));
    }
    if (stockPacks.present) {
      map['stock_packs'] = Variable<int>(stockPacks.value);
    }
    if (stockUnits.present) {
      map['stock_units'] = Variable<int>(stockUnits.value);
    }
    if (minStockAlert.present) {
      map['min_stock_alert'] = Variable<int>(minStockAlert.value);
    }
    if (expiryDate.present) {
      map['expiry_date'] = Variable<String>(expiryDate.value);
    }
    if (shelfLocation.present) {
      map['shelf_location'] = Variable<String>(shelfLocation.value);
    }
    if (activeSubstance.present) {
      map['active_substance'] = Variable<String>(activeSubstance.value);
    }
    if (barcode.present) {
      map['barcode'] = Variable<String>(barcode.value);
    }
    if (barcodes.present) {
      map['barcodes'] = Variable<String>(barcodes.value);
    }
    if (nameAr.present) {
      map['name_ar'] = Variable<String>(nameAr.value);
    }
    if (englishName.present) {
      map['english_name'] = Variable<String>(englishName.value);
    }
    if (company.present) {
      map['company'] = Variable<String>(company.value);
    }
    if (matchState.present) {
      map['match_state'] = Variable<String>(matchState.value);
    }
    if (category.present) {
      map['category'] = Variable<String>(category.value);
    }
    if (form.present) {
      map['form'] = Variable<String>(form.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<String>(updatedAt.value);
    }
    if (hidden.present) {
      map['hidden'] = Variable<bool>(hidden.value);
    }
    if (rev.present) {
      map['rev'] = Variable<int>(rev.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ItemsCompanion(')
          ..write('id: $id, ')
          ..write('itemCode: $itemCode, ')
          ..write('name: $name, ')
          ..write('commercialName: $commercialName, ')
          ..write('catalogId: $catalogId, ')
          ..write('parts: $parts, ')
          ..write('salesPrice: $salesPrice, ')
          ..write('costPrice: $costPrice, ')
          ..write('stockPacks: $stockPacks, ')
          ..write('stockUnits: $stockUnits, ')
          ..write('minStockAlert: $minStockAlert, ')
          ..write('expiryDate: $expiryDate, ')
          ..write('shelfLocation: $shelfLocation, ')
          ..write('activeSubstance: $activeSubstance, ')
          ..write('barcode: $barcode, ')
          ..write('barcodes: $barcodes, ')
          ..write('nameAr: $nameAr, ')
          ..write('englishName: $englishName, ')
          ..write('company: $company, ')
          ..write('matchState: $matchState, ')
          ..write('category: $category, ')
          ..write('form: $form, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('hidden: $hidden, ')
          ..write('rev: $rev')
          ..write(')'))
        .toString();
  }
}

class $VendorsTable extends Vendors with TableInfo<$VendorsTable, VendorRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $VendorsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
      'name', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _shortnameMeta =
      const VerificationMeta('shortname');
  @override
  late final GeneratedColumn<String> shortname = GeneratedColumn<String>(
      'shortname', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _telephoneMeta =
      const VerificationMeta('telephone');
  @override
  late final GeneratedColumn<String> telephone = GeneratedColumn<String>(
      'telephone', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  @override
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
      'type', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('supplier'));
  static const VerificationMeta _addressMeta =
      const VerificationMeta('address');
  @override
  late final GeneratedColumn<String> address = GeneratedColumn<String>(
      'address', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _tradeDiscountMeta =
      const VerificationMeta('tradeDiscount');
  @override
  late final GeneratedColumn<int> tradeDiscount = GeneratedColumn<int>(
      'trade_discount', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _extraDiscountMeta =
      const VerificationMeta('extraDiscount');
  @override
  late final GeneratedColumn<int> extraDiscount = GeneratedColumn<int>(
      'extra_discount', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
      'notes', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _activeMeta = const VerificationMeta('active');
  @override
  late final GeneratedColumn<bool> active = GeneratedColumn<bool>(
      'active', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("active" IN (0, 1))'),
      defaultValue: const Constant(true));
  @override
  late final GeneratedColumnWithTypeConverter<Money, int> minimumOrder =
      GeneratedColumn<int>('minimum_order', aliasedName, false,
              type: DriftSqlType.int,
              requiredDuringInsert: false,
              defaultValue: const Constant(0))
          .withConverter<Money>($VendorsTable.$converterminimumOrder);
  static const VerificationMeta _paymentTermsDaysMeta =
      const VerificationMeta('paymentTermsDays');
  @override
  late final GeneratedColumn<int> paymentTermsDays = GeneratedColumn<int>(
      'payment_terms_days', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _updatedAtMeta =
      const VerificationMeta('updatedAt');
  @override
  late final GeneratedColumn<String> updatedAt = GeneratedColumn<String>(
      'updated_at', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _revMeta = const VerificationMeta('rev');
  @override
  late final GeneratedColumn<int> rev = GeneratedColumn<int>(
      'rev', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(1));
  @override
  List<GeneratedColumn> get $columns => [
        id,
        name,
        shortname,
        telephone,
        type,
        address,
        tradeDiscount,
        extraDiscount,
        notes,
        active,
        minimumOrder,
        paymentTermsDays,
        updatedAt,
        rev
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'vendors';
  @override
  VerificationContext validateIntegrity(Insertable<VendorRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
          _nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('shortname')) {
      context.handle(_shortnameMeta,
          shortname.isAcceptableOrUnknown(data['shortname']!, _shortnameMeta));
    }
    if (data.containsKey('telephone')) {
      context.handle(_telephoneMeta,
          telephone.isAcceptableOrUnknown(data['telephone']!, _telephoneMeta));
    }
    if (data.containsKey('type')) {
      context.handle(
          _typeMeta, type.isAcceptableOrUnknown(data['type']!, _typeMeta));
    }
    if (data.containsKey('address')) {
      context.handle(_addressMeta,
          address.isAcceptableOrUnknown(data['address']!, _addressMeta));
    }
    if (data.containsKey('trade_discount')) {
      context.handle(
          _tradeDiscountMeta,
          tradeDiscount.isAcceptableOrUnknown(
              data['trade_discount']!, _tradeDiscountMeta));
    }
    if (data.containsKey('extra_discount')) {
      context.handle(
          _extraDiscountMeta,
          extraDiscount.isAcceptableOrUnknown(
              data['extra_discount']!, _extraDiscountMeta));
    }
    if (data.containsKey('notes')) {
      context.handle(
          _notesMeta, notes.isAcceptableOrUnknown(data['notes']!, _notesMeta));
    }
    if (data.containsKey('active')) {
      context.handle(_activeMeta,
          active.isAcceptableOrUnknown(data['active']!, _activeMeta));
    }
    if (data.containsKey('payment_terms_days')) {
      context.handle(
          _paymentTermsDaysMeta,
          paymentTermsDays.isAcceptableOrUnknown(
              data['payment_terms_days']!, _paymentTermsDaysMeta));
    }
    if (data.containsKey('updated_at')) {
      context.handle(_updatedAtMeta,
          updatedAt.isAcceptableOrUnknown(data['updated_at']!, _updatedAtMeta));
    }
    if (data.containsKey('rev')) {
      context.handle(
          _revMeta, rev.isAcceptableOrUnknown(data['rev']!, _revMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  VendorRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return VendorRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      name: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      shortname: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}shortname'])!,
      telephone: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}telephone'])!,
      type: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}type'])!,
      address: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}address']),
      tradeDiscount: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}trade_discount'])!,
      extraDiscount: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}extra_discount'])!,
      notes: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}notes']),
      active: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}active'])!,
      minimumOrder: $VendorsTable.$converterminimumOrder.fromSql(
          attachedDatabase.typeMapping.read(
              DriftSqlType.int, data['${effectivePrefix}minimum_order'])!),
      paymentTermsDays: attachedDatabase.typeMapping.read(
          DriftSqlType.int, data['${effectivePrefix}payment_terms_days'])!,
      updatedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}updated_at']),
      rev: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}rev'])!,
    );
  }

  @override
  $VendorsTable createAlias(String alias) {
    return $VendorsTable(attachedDatabase, alias);
  }

  static TypeConverter<Money, int> $converterminimumOrder =
      const MoneyConverter();
}

class VendorRow extends DataClass implements Insertable<VendorRow> {
  final int id;
  final String name;
  final String shortname;
  final String telephone;
  final String type;
  final String? address;
  final int tradeDiscount;
  final int extraDiscount;
  final String? notes;
  final bool active;
  final Money minimumOrder;
  final int paymentTermsDays;
  final String? updatedAt;
  final int rev;
  const VendorRow(
      {required this.id,
      required this.name,
      required this.shortname,
      required this.telephone,
      required this.type,
      this.address,
      required this.tradeDiscount,
      required this.extraDiscount,
      this.notes,
      required this.active,
      required this.minimumOrder,
      required this.paymentTermsDays,
      this.updatedAt,
      required this.rev});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    map['shortname'] = Variable<String>(shortname);
    map['telephone'] = Variable<String>(telephone);
    map['type'] = Variable<String>(type);
    if (!nullToAbsent || address != null) {
      map['address'] = Variable<String>(address);
    }
    map['trade_discount'] = Variable<int>(tradeDiscount);
    map['extra_discount'] = Variable<int>(extraDiscount);
    if (!nullToAbsent || notes != null) {
      map['notes'] = Variable<String>(notes);
    }
    map['active'] = Variable<bool>(active);
    {
      map['minimum_order'] = Variable<int>(
          $VendorsTable.$converterminimumOrder.toSql(minimumOrder));
    }
    map['payment_terms_days'] = Variable<int>(paymentTermsDays);
    if (!nullToAbsent || updatedAt != null) {
      map['updated_at'] = Variable<String>(updatedAt);
    }
    map['rev'] = Variable<int>(rev);
    return map;
  }

  VendorsCompanion toCompanion(bool nullToAbsent) {
    return VendorsCompanion(
      id: Value(id),
      name: Value(name),
      shortname: Value(shortname),
      telephone: Value(telephone),
      type: Value(type),
      address: address == null && nullToAbsent
          ? const Value.absent()
          : Value(address),
      tradeDiscount: Value(tradeDiscount),
      extraDiscount: Value(extraDiscount),
      notes:
          notes == null && nullToAbsent ? const Value.absent() : Value(notes),
      active: Value(active),
      minimumOrder: Value(minimumOrder),
      paymentTermsDays: Value(paymentTermsDays),
      updatedAt: updatedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(updatedAt),
      rev: Value(rev),
    );
  }

  factory VendorRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return VendorRow(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      shortname: serializer.fromJson<String>(json['shortname']),
      telephone: serializer.fromJson<String>(json['telephone']),
      type: serializer.fromJson<String>(json['type']),
      address: serializer.fromJson<String?>(json['address']),
      tradeDiscount: serializer.fromJson<int>(json['tradeDiscount']),
      extraDiscount: serializer.fromJson<int>(json['extraDiscount']),
      notes: serializer.fromJson<String?>(json['notes']),
      active: serializer.fromJson<bool>(json['active']),
      minimumOrder: serializer.fromJson<Money>(json['minimumOrder']),
      paymentTermsDays: serializer.fromJson<int>(json['paymentTermsDays']),
      updatedAt: serializer.fromJson<String?>(json['updatedAt']),
      rev: serializer.fromJson<int>(json['rev']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'shortname': serializer.toJson<String>(shortname),
      'telephone': serializer.toJson<String>(telephone),
      'type': serializer.toJson<String>(type),
      'address': serializer.toJson<String?>(address),
      'tradeDiscount': serializer.toJson<int>(tradeDiscount),
      'extraDiscount': serializer.toJson<int>(extraDiscount),
      'notes': serializer.toJson<String?>(notes),
      'active': serializer.toJson<bool>(active),
      'minimumOrder': serializer.toJson<Money>(minimumOrder),
      'paymentTermsDays': serializer.toJson<int>(paymentTermsDays),
      'updatedAt': serializer.toJson<String?>(updatedAt),
      'rev': serializer.toJson<int>(rev),
    };
  }

  VendorRow copyWith(
          {int? id,
          String? name,
          String? shortname,
          String? telephone,
          String? type,
          Value<String?> address = const Value.absent(),
          int? tradeDiscount,
          int? extraDiscount,
          Value<String?> notes = const Value.absent(),
          bool? active,
          Money? minimumOrder,
          int? paymentTermsDays,
          Value<String?> updatedAt = const Value.absent(),
          int? rev}) =>
      VendorRow(
        id: id ?? this.id,
        name: name ?? this.name,
        shortname: shortname ?? this.shortname,
        telephone: telephone ?? this.telephone,
        type: type ?? this.type,
        address: address.present ? address.value : this.address,
        tradeDiscount: tradeDiscount ?? this.tradeDiscount,
        extraDiscount: extraDiscount ?? this.extraDiscount,
        notes: notes.present ? notes.value : this.notes,
        active: active ?? this.active,
        minimumOrder: minimumOrder ?? this.minimumOrder,
        paymentTermsDays: paymentTermsDays ?? this.paymentTermsDays,
        updatedAt: updatedAt.present ? updatedAt.value : this.updatedAt,
        rev: rev ?? this.rev,
      );
  VendorRow copyWithCompanion(VendorsCompanion data) {
    return VendorRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      shortname: data.shortname.present ? data.shortname.value : this.shortname,
      telephone: data.telephone.present ? data.telephone.value : this.telephone,
      type: data.type.present ? data.type.value : this.type,
      address: data.address.present ? data.address.value : this.address,
      tradeDiscount: data.tradeDiscount.present
          ? data.tradeDiscount.value
          : this.tradeDiscount,
      extraDiscount: data.extraDiscount.present
          ? data.extraDiscount.value
          : this.extraDiscount,
      notes: data.notes.present ? data.notes.value : this.notes,
      active: data.active.present ? data.active.value : this.active,
      minimumOrder: data.minimumOrder.present
          ? data.minimumOrder.value
          : this.minimumOrder,
      paymentTermsDays: data.paymentTermsDays.present
          ? data.paymentTermsDays.value
          : this.paymentTermsDays,
      updatedAt: data.updatedAt.present ? data.updatedAt.value : this.updatedAt,
      rev: data.rev.present ? data.rev.value : this.rev,
    );
  }

  @override
  String toString() {
    return (StringBuffer('VendorRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('shortname: $shortname, ')
          ..write('telephone: $telephone, ')
          ..write('type: $type, ')
          ..write('address: $address, ')
          ..write('tradeDiscount: $tradeDiscount, ')
          ..write('extraDiscount: $extraDiscount, ')
          ..write('notes: $notes, ')
          ..write('active: $active, ')
          ..write('minimumOrder: $minimumOrder, ')
          ..write('paymentTermsDays: $paymentTermsDays, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rev: $rev')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id,
      name,
      shortname,
      telephone,
      type,
      address,
      tradeDiscount,
      extraDiscount,
      notes,
      active,
      minimumOrder,
      paymentTermsDays,
      updatedAt,
      rev);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is VendorRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.shortname == this.shortname &&
          other.telephone == this.telephone &&
          other.type == this.type &&
          other.address == this.address &&
          other.tradeDiscount == this.tradeDiscount &&
          other.extraDiscount == this.extraDiscount &&
          other.notes == this.notes &&
          other.active == this.active &&
          other.minimumOrder == this.minimumOrder &&
          other.paymentTermsDays == this.paymentTermsDays &&
          other.updatedAt == this.updatedAt &&
          other.rev == this.rev);
}

class VendorsCompanion extends UpdateCompanion<VendorRow> {
  final Value<int> id;
  final Value<String> name;
  final Value<String> shortname;
  final Value<String> telephone;
  final Value<String> type;
  final Value<String?> address;
  final Value<int> tradeDiscount;
  final Value<int> extraDiscount;
  final Value<String?> notes;
  final Value<bool> active;
  final Value<Money> minimumOrder;
  final Value<int> paymentTermsDays;
  final Value<String?> updatedAt;
  final Value<int> rev;
  const VendorsCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.shortname = const Value.absent(),
    this.telephone = const Value.absent(),
    this.type = const Value.absent(),
    this.address = const Value.absent(),
    this.tradeDiscount = const Value.absent(),
    this.extraDiscount = const Value.absent(),
    this.notes = const Value.absent(),
    this.active = const Value.absent(),
    this.minimumOrder = const Value.absent(),
    this.paymentTermsDays = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rev = const Value.absent(),
  });
  VendorsCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    this.shortname = const Value.absent(),
    this.telephone = const Value.absent(),
    this.type = const Value.absent(),
    this.address = const Value.absent(),
    this.tradeDiscount = const Value.absent(),
    this.extraDiscount = const Value.absent(),
    this.notes = const Value.absent(),
    this.active = const Value.absent(),
    this.minimumOrder = const Value.absent(),
    this.paymentTermsDays = const Value.absent(),
    this.updatedAt = const Value.absent(),
    this.rev = const Value.absent(),
  }) : name = Value(name);
  static Insertable<VendorRow> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<String>? shortname,
    Expression<String>? telephone,
    Expression<String>? type,
    Expression<String>? address,
    Expression<int>? tradeDiscount,
    Expression<int>? extraDiscount,
    Expression<String>? notes,
    Expression<bool>? active,
    Expression<int>? minimumOrder,
    Expression<int>? paymentTermsDays,
    Expression<String>? updatedAt,
    Expression<int>? rev,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (shortname != null) 'shortname': shortname,
      if (telephone != null) 'telephone': telephone,
      if (type != null) 'type': type,
      if (address != null) 'address': address,
      if (tradeDiscount != null) 'trade_discount': tradeDiscount,
      if (extraDiscount != null) 'extra_discount': extraDiscount,
      if (notes != null) 'notes': notes,
      if (active != null) 'active': active,
      if (minimumOrder != null) 'minimum_order': minimumOrder,
      if (paymentTermsDays != null) 'payment_terms_days': paymentTermsDays,
      if (updatedAt != null) 'updated_at': updatedAt,
      if (rev != null) 'rev': rev,
    });
  }

  VendorsCompanion copyWith(
      {Value<int>? id,
      Value<String>? name,
      Value<String>? shortname,
      Value<String>? telephone,
      Value<String>? type,
      Value<String?>? address,
      Value<int>? tradeDiscount,
      Value<int>? extraDiscount,
      Value<String?>? notes,
      Value<bool>? active,
      Value<Money>? minimumOrder,
      Value<int>? paymentTermsDays,
      Value<String?>? updatedAt,
      Value<int>? rev}) {
    return VendorsCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      shortname: shortname ?? this.shortname,
      telephone: telephone ?? this.telephone,
      type: type ?? this.type,
      address: address ?? this.address,
      tradeDiscount: tradeDiscount ?? this.tradeDiscount,
      extraDiscount: extraDiscount ?? this.extraDiscount,
      notes: notes ?? this.notes,
      active: active ?? this.active,
      minimumOrder: minimumOrder ?? this.minimumOrder,
      paymentTermsDays: paymentTermsDays ?? this.paymentTermsDays,
      updatedAt: updatedAt ?? this.updatedAt,
      rev: rev ?? this.rev,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (shortname.present) {
      map['shortname'] = Variable<String>(shortname.value);
    }
    if (telephone.present) {
      map['telephone'] = Variable<String>(telephone.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (address.present) {
      map['address'] = Variable<String>(address.value);
    }
    if (tradeDiscount.present) {
      map['trade_discount'] = Variable<int>(tradeDiscount.value);
    }
    if (extraDiscount.present) {
      map['extra_discount'] = Variable<int>(extraDiscount.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (active.present) {
      map['active'] = Variable<bool>(active.value);
    }
    if (minimumOrder.present) {
      map['minimum_order'] = Variable<int>(
          $VendorsTable.$converterminimumOrder.toSql(minimumOrder.value));
    }
    if (paymentTermsDays.present) {
      map['payment_terms_days'] = Variable<int>(paymentTermsDays.value);
    }
    if (updatedAt.present) {
      map['updated_at'] = Variable<String>(updatedAt.value);
    }
    if (rev.present) {
      map['rev'] = Variable<int>(rev.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('VendorsCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('shortname: $shortname, ')
          ..write('telephone: $telephone, ')
          ..write('type: $type, ')
          ..write('address: $address, ')
          ..write('tradeDiscount: $tradeDiscount, ')
          ..write('extraDiscount: $extraDiscount, ')
          ..write('notes: $notes, ')
          ..write('active: $active, ')
          ..write('minimumOrder: $minimumOrder, ')
          ..write('paymentTermsDays: $paymentTermsDays, ')
          ..write('updatedAt: $updatedAt, ')
          ..write('rev: $rev')
          ..write(')'))
        .toString();
  }
}

class $PosTicketsTable extends PosTickets
    with TableInfo<$PosTicketsTable, TicketRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PosTicketsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _ticketNumberMeta =
      const VerificationMeta('ticketNumber');
  @override
  late final GeneratedColumn<String> ticketNumber = GeneratedColumn<String>(
      'ticket_number', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _dateMeta = const VerificationMeta('date');
  @override
  late final GeneratedColumn<String> date = GeneratedColumn<String>(
      'date', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _dateIsoMeta =
      const VerificationMeta('dateIso');
  @override
  late final GeneratedColumn<String> dateIso = GeneratedColumn<String>(
      'date_iso', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _timeMeta = const VerificationMeta('time');
  @override
  late final GeneratedColumn<String> time = GeneratedColumn<String>(
      'time', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _typeMeta = const VerificationMeta('type');
  @override
  late final GeneratedColumn<String> type = GeneratedColumn<String>(
      'type', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('cash'));
  static const VerificationMeta _cashierMeta =
      const VerificationMeta('cashier');
  @override
  late final GeneratedColumn<String> cashier = GeneratedColumn<String>(
      'cashier', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _shiftIdMeta =
      const VerificationMeta('shiftId');
  @override
  late final GeneratedColumn<int> shiftId = GeneratedColumn<int>(
      'shift_id', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _originalTicketIdMeta =
      const VerificationMeta('originalTicketId');
  @override
  late final GeneratedColumn<String> originalTicketId = GeneratedColumn<String>(
      'original_ticket_id', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _customerNameMeta =
      const VerificationMeta('customerName');
  @override
  late final GeneratedColumn<String> customerName = GeneratedColumn<String>(
      'customer_name', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _customerPhoneMeta =
      const VerificationMeta('customerPhone');
  @override
  late final GeneratedColumn<String> customerPhone = GeneratedColumn<String>(
      'customer_phone', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _deliveryAddressMeta =
      const VerificationMeta('deliveryAddress');
  @override
  late final GeneratedColumn<String> deliveryAddress = GeneratedColumn<String>(
      'delivery_address', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  @override
  late final GeneratedColumnWithTypeConverter<Money, int> deliveryFee =
      GeneratedColumn<int>('delivery_fee', aliasedName, false,
              type: DriftSqlType.int,
              requiredDuringInsert: false,
              defaultValue: const Constant(0))
          .withConverter<Money>($PosTicketsTable.$converterdeliveryFee);
  @override
  late final GeneratedColumnWithTypeConverter<Money, int> subtotal =
      GeneratedColumn<int>('subtotal', aliasedName, false,
              type: DriftSqlType.int,
              requiredDuringInsert: false,
              defaultValue: const Constant(0))
          .withConverter<Money>($PosTicketsTable.$convertersubtotal);
  @override
  late final GeneratedColumnWithTypeConverter<Money, int> discount =
      GeneratedColumn<int>('discount', aliasedName, false,
              type: DriftSqlType.int,
              requiredDuringInsert: false,
              defaultValue: const Constant(0))
          .withConverter<Money>($PosTicketsTable.$converterdiscount);
  @override
  late final GeneratedColumnWithTypeConverter<Money, int> grandTotal =
      GeneratedColumn<int>('grand_total', aliasedName, false,
              type: DriftSqlType.int,
              requiredDuringInsert: false,
              defaultValue: const Constant(0))
          .withConverter<Money>($PosTicketsTable.$convertergrandTotal);
  @override
  late final GeneratedColumnWithTypeConverter<Money, int> paidAmount =
      GeneratedColumn<int>('paid_amount', aliasedName, false,
              type: DriftSqlType.int,
              requiredDuringInsert: false,
              defaultValue: const Constant(0))
          .withConverter<Money>($PosTicketsTable.$converterpaidAmount);
  @override
  late final GeneratedColumnWithTypeConverter<Money, int> changeAmount =
      GeneratedColumn<int>('change_amount', aliasedName, false,
              type: DriftSqlType.int,
              requiredDuringInsert: false,
              defaultValue: const Constant(0))
          .withConverter<Money>($PosTicketsTable.$converterchangeAmount);
  static const VerificationMeta _paymentMethodMeta =
      const VerificationMeta('paymentMethod');
  @override
  late final GeneratedColumn<String> paymentMethod = GeneratedColumn<String>(
      'payment_method', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('cash'));
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
      'status', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('completed'));
  static const VerificationMeta _linesMeta = const VerificationMeta('lines');
  @override
  late final GeneratedColumn<String> lines = GeneratedColumn<String>(
      'lines', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('[]'));
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<String> createdAt = GeneratedColumn<String>(
      'created_at', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _syncedAtMeta =
      const VerificationMeta('syncedAt');
  @override
  late final GeneratedColumn<String> syncedAt = GeneratedColumn<String>(
      'synced_at', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _revMeta = const VerificationMeta('rev');
  @override
  late final GeneratedColumn<int> rev = GeneratedColumn<int>(
      'rev', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(1));
  @override
  List<GeneratedColumn> get $columns => [
        id,
        ticketNumber,
        date,
        dateIso,
        time,
        type,
        cashier,
        shiftId,
        originalTicketId,
        customerName,
        customerPhone,
        deliveryAddress,
        deliveryFee,
        subtotal,
        discount,
        grandTotal,
        paidAmount,
        changeAmount,
        paymentMethod,
        status,
        lines,
        createdAt,
        syncedAt,
        rev
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'pos_tickets';
  @override
  VerificationContext validateIntegrity(Insertable<TicketRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('ticket_number')) {
      context.handle(
          _ticketNumberMeta,
          ticketNumber.isAcceptableOrUnknown(
              data['ticket_number']!, _ticketNumberMeta));
    }
    if (data.containsKey('date')) {
      context.handle(
          _dateMeta, date.isAcceptableOrUnknown(data['date']!, _dateMeta));
    }
    if (data.containsKey('date_iso')) {
      context.handle(_dateIsoMeta,
          dateIso.isAcceptableOrUnknown(data['date_iso']!, _dateIsoMeta));
    }
    if (data.containsKey('time')) {
      context.handle(
          _timeMeta, time.isAcceptableOrUnknown(data['time']!, _timeMeta));
    }
    if (data.containsKey('type')) {
      context.handle(
          _typeMeta, type.isAcceptableOrUnknown(data['type']!, _typeMeta));
    }
    if (data.containsKey('cashier')) {
      context.handle(_cashierMeta,
          cashier.isAcceptableOrUnknown(data['cashier']!, _cashierMeta));
    }
    if (data.containsKey('shift_id')) {
      context.handle(_shiftIdMeta,
          shiftId.isAcceptableOrUnknown(data['shift_id']!, _shiftIdMeta));
    }
    if (data.containsKey('original_ticket_id')) {
      context.handle(
          _originalTicketIdMeta,
          originalTicketId.isAcceptableOrUnknown(
              data['original_ticket_id']!, _originalTicketIdMeta));
    }
    if (data.containsKey('customer_name')) {
      context.handle(
          _customerNameMeta,
          customerName.isAcceptableOrUnknown(
              data['customer_name']!, _customerNameMeta));
    }
    if (data.containsKey('customer_phone')) {
      context.handle(
          _customerPhoneMeta,
          customerPhone.isAcceptableOrUnknown(
              data['customer_phone']!, _customerPhoneMeta));
    }
    if (data.containsKey('delivery_address')) {
      context.handle(
          _deliveryAddressMeta,
          deliveryAddress.isAcceptableOrUnknown(
              data['delivery_address']!, _deliveryAddressMeta));
    }
    if (data.containsKey('payment_method')) {
      context.handle(
          _paymentMethodMeta,
          paymentMethod.isAcceptableOrUnknown(
              data['payment_method']!, _paymentMethodMeta));
    }
    if (data.containsKey('status')) {
      context.handle(_statusMeta,
          status.isAcceptableOrUnknown(data['status']!, _statusMeta));
    }
    if (data.containsKey('lines')) {
      context.handle(
          _linesMeta, lines.isAcceptableOrUnknown(data['lines']!, _linesMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    }
    if (data.containsKey('synced_at')) {
      context.handle(_syncedAtMeta,
          syncedAt.isAcceptableOrUnknown(data['synced_at']!, _syncedAtMeta));
    }
    if (data.containsKey('rev')) {
      context.handle(
          _revMeta, rev.isAcceptableOrUnknown(data['rev']!, _revMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  TicketRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return TicketRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      ticketNumber: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}ticket_number']),
      date: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}date']),
      dateIso: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}date_iso']),
      time: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}time']),
      type: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}type'])!,
      cashier: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}cashier']),
      shiftId: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}shift_id']),
      originalTicketId: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}original_ticket_id']),
      customerName: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}customer_name']),
      customerPhone: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}customer_phone']),
      deliveryAddress: attachedDatabase.typeMapping.read(
          DriftSqlType.string, data['${effectivePrefix}delivery_address']),
      deliveryFee: $PosTicketsTable.$converterdeliveryFee.fromSql(
          attachedDatabase.typeMapping
              .read(DriftSqlType.int, data['${effectivePrefix}delivery_fee'])!),
      subtotal: $PosTicketsTable.$convertersubtotal.fromSql(attachedDatabase
          .typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}subtotal'])!),
      discount: $PosTicketsTable.$converterdiscount.fromSql(attachedDatabase
          .typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}discount'])!),
      grandTotal: $PosTicketsTable.$convertergrandTotal.fromSql(attachedDatabase
          .typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}grand_total'])!),
      paidAmount: $PosTicketsTable.$converterpaidAmount.fromSql(attachedDatabase
          .typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}paid_amount'])!),
      changeAmount: $PosTicketsTable.$converterchangeAmount.fromSql(
          attachedDatabase.typeMapping.read(
              DriftSqlType.int, data['${effectivePrefix}change_amount'])!),
      paymentMethod: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}payment_method'])!,
      status: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}status'])!,
      lines: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}lines'])!,
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}created_at']),
      syncedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}synced_at']),
      rev: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}rev'])!,
    );
  }

  @override
  $PosTicketsTable createAlias(String alias) {
    return $PosTicketsTable(attachedDatabase, alias);
  }

  static TypeConverter<Money, int> $converterdeliveryFee =
      const MoneyConverter();
  static TypeConverter<Money, int> $convertersubtotal = const MoneyConverter();
  static TypeConverter<Money, int> $converterdiscount = const MoneyConverter();
  static TypeConverter<Money, int> $convertergrandTotal =
      const MoneyConverter();
  static TypeConverter<Money, int> $converterpaidAmount =
      const MoneyConverter();
  static TypeConverter<Money, int> $converterchangeAmount =
      const MoneyConverter();
}

class TicketRow extends DataClass implements Insertable<TicketRow> {
  final String id;
  final String? ticketNumber;

  /// The day as it is printed, dd/MM/yyyy.
  final String? date;

  /// The same day as yyyy-MM-dd, so a range of days is a range of strings and
  /// not a walk through every row.
  final String? dateIso;
  final String? time;
  final String type;
  final String? cashier;
  final int? shiftId;

  /// The ticket a return came from. Null on a sale, and null on a return
  /// written before this column existed - those are found by their movement.
  final String? originalTicketId;
  final String? customerName;
  final String? customerPhone;
  final String? deliveryAddress;
  final Money deliveryFee;
  final Money subtotal;
  final Money discount;
  final Money grandTotal;
  final Money paidAmount;
  final Money changeAmount;
  final String paymentMethod;
  final String status;
  final String lines;
  final String? createdAt;
  final String? syncedAt;
  final int rev;
  const TicketRow(
      {required this.id,
      this.ticketNumber,
      this.date,
      this.dateIso,
      this.time,
      required this.type,
      this.cashier,
      this.shiftId,
      this.originalTicketId,
      this.customerName,
      this.customerPhone,
      this.deliveryAddress,
      required this.deliveryFee,
      required this.subtotal,
      required this.discount,
      required this.grandTotal,
      required this.paidAmount,
      required this.changeAmount,
      required this.paymentMethod,
      required this.status,
      required this.lines,
      this.createdAt,
      this.syncedAt,
      required this.rev});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || ticketNumber != null) {
      map['ticket_number'] = Variable<String>(ticketNumber);
    }
    if (!nullToAbsent || date != null) {
      map['date'] = Variable<String>(date);
    }
    if (!nullToAbsent || dateIso != null) {
      map['date_iso'] = Variable<String>(dateIso);
    }
    if (!nullToAbsent || time != null) {
      map['time'] = Variable<String>(time);
    }
    map['type'] = Variable<String>(type);
    if (!nullToAbsent || cashier != null) {
      map['cashier'] = Variable<String>(cashier);
    }
    if (!nullToAbsent || shiftId != null) {
      map['shift_id'] = Variable<int>(shiftId);
    }
    if (!nullToAbsent || originalTicketId != null) {
      map['original_ticket_id'] = Variable<String>(originalTicketId);
    }
    if (!nullToAbsent || customerName != null) {
      map['customer_name'] = Variable<String>(customerName);
    }
    if (!nullToAbsent || customerPhone != null) {
      map['customer_phone'] = Variable<String>(customerPhone);
    }
    if (!nullToAbsent || deliveryAddress != null) {
      map['delivery_address'] = Variable<String>(deliveryAddress);
    }
    {
      map['delivery_fee'] = Variable<int>(
          $PosTicketsTable.$converterdeliveryFee.toSql(deliveryFee));
    }
    {
      map['subtotal'] =
          Variable<int>($PosTicketsTable.$convertersubtotal.toSql(subtotal));
    }
    {
      map['discount'] =
          Variable<int>($PosTicketsTable.$converterdiscount.toSql(discount));
    }
    {
      map['grand_total'] = Variable<int>(
          $PosTicketsTable.$convertergrandTotal.toSql(grandTotal));
    }
    {
      map['paid_amount'] = Variable<int>(
          $PosTicketsTable.$converterpaidAmount.toSql(paidAmount));
    }
    {
      map['change_amount'] = Variable<int>(
          $PosTicketsTable.$converterchangeAmount.toSql(changeAmount));
    }
    map['payment_method'] = Variable<String>(paymentMethod);
    map['status'] = Variable<String>(status);
    map['lines'] = Variable<String>(lines);
    if (!nullToAbsent || createdAt != null) {
      map['created_at'] = Variable<String>(createdAt);
    }
    if (!nullToAbsent || syncedAt != null) {
      map['synced_at'] = Variable<String>(syncedAt);
    }
    map['rev'] = Variable<int>(rev);
    return map;
  }

  PosTicketsCompanion toCompanion(bool nullToAbsent) {
    return PosTicketsCompanion(
      id: Value(id),
      ticketNumber: ticketNumber == null && nullToAbsent
          ? const Value.absent()
          : Value(ticketNumber),
      date: date == null && nullToAbsent ? const Value.absent() : Value(date),
      dateIso: dateIso == null && nullToAbsent
          ? const Value.absent()
          : Value(dateIso),
      time: time == null && nullToAbsent ? const Value.absent() : Value(time),
      type: Value(type),
      cashier: cashier == null && nullToAbsent
          ? const Value.absent()
          : Value(cashier),
      shiftId: shiftId == null && nullToAbsent
          ? const Value.absent()
          : Value(shiftId),
      originalTicketId: originalTicketId == null && nullToAbsent
          ? const Value.absent()
          : Value(originalTicketId),
      customerName: customerName == null && nullToAbsent
          ? const Value.absent()
          : Value(customerName),
      customerPhone: customerPhone == null && nullToAbsent
          ? const Value.absent()
          : Value(customerPhone),
      deliveryAddress: deliveryAddress == null && nullToAbsent
          ? const Value.absent()
          : Value(deliveryAddress),
      deliveryFee: Value(deliveryFee),
      subtotal: Value(subtotal),
      discount: Value(discount),
      grandTotal: Value(grandTotal),
      paidAmount: Value(paidAmount),
      changeAmount: Value(changeAmount),
      paymentMethod: Value(paymentMethod),
      status: Value(status),
      lines: Value(lines),
      createdAt: createdAt == null && nullToAbsent
          ? const Value.absent()
          : Value(createdAt),
      syncedAt: syncedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(syncedAt),
      rev: Value(rev),
    );
  }

  factory TicketRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return TicketRow(
      id: serializer.fromJson<String>(json['id']),
      ticketNumber: serializer.fromJson<String?>(json['ticketNumber']),
      date: serializer.fromJson<String?>(json['date']),
      dateIso: serializer.fromJson<String?>(json['dateIso']),
      time: serializer.fromJson<String?>(json['time']),
      type: serializer.fromJson<String>(json['type']),
      cashier: serializer.fromJson<String?>(json['cashier']),
      shiftId: serializer.fromJson<int?>(json['shiftId']),
      originalTicketId: serializer.fromJson<String?>(json['originalTicketId']),
      customerName: serializer.fromJson<String?>(json['customerName']),
      customerPhone: serializer.fromJson<String?>(json['customerPhone']),
      deliveryAddress: serializer.fromJson<String?>(json['deliveryAddress']),
      deliveryFee: serializer.fromJson<Money>(json['deliveryFee']),
      subtotal: serializer.fromJson<Money>(json['subtotal']),
      discount: serializer.fromJson<Money>(json['discount']),
      grandTotal: serializer.fromJson<Money>(json['grandTotal']),
      paidAmount: serializer.fromJson<Money>(json['paidAmount']),
      changeAmount: serializer.fromJson<Money>(json['changeAmount']),
      paymentMethod: serializer.fromJson<String>(json['paymentMethod']),
      status: serializer.fromJson<String>(json['status']),
      lines: serializer.fromJson<String>(json['lines']),
      createdAt: serializer.fromJson<String?>(json['createdAt']),
      syncedAt: serializer.fromJson<String?>(json['syncedAt']),
      rev: serializer.fromJson<int>(json['rev']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'ticketNumber': serializer.toJson<String?>(ticketNumber),
      'date': serializer.toJson<String?>(date),
      'dateIso': serializer.toJson<String?>(dateIso),
      'time': serializer.toJson<String?>(time),
      'type': serializer.toJson<String>(type),
      'cashier': serializer.toJson<String?>(cashier),
      'shiftId': serializer.toJson<int?>(shiftId),
      'originalTicketId': serializer.toJson<String?>(originalTicketId),
      'customerName': serializer.toJson<String?>(customerName),
      'customerPhone': serializer.toJson<String?>(customerPhone),
      'deliveryAddress': serializer.toJson<String?>(deliveryAddress),
      'deliveryFee': serializer.toJson<Money>(deliveryFee),
      'subtotal': serializer.toJson<Money>(subtotal),
      'discount': serializer.toJson<Money>(discount),
      'grandTotal': serializer.toJson<Money>(grandTotal),
      'paidAmount': serializer.toJson<Money>(paidAmount),
      'changeAmount': serializer.toJson<Money>(changeAmount),
      'paymentMethod': serializer.toJson<String>(paymentMethod),
      'status': serializer.toJson<String>(status),
      'lines': serializer.toJson<String>(lines),
      'createdAt': serializer.toJson<String?>(createdAt),
      'syncedAt': serializer.toJson<String?>(syncedAt),
      'rev': serializer.toJson<int>(rev),
    };
  }

  TicketRow copyWith(
          {String? id,
          Value<String?> ticketNumber = const Value.absent(),
          Value<String?> date = const Value.absent(),
          Value<String?> dateIso = const Value.absent(),
          Value<String?> time = const Value.absent(),
          String? type,
          Value<String?> cashier = const Value.absent(),
          Value<int?> shiftId = const Value.absent(),
          Value<String?> originalTicketId = const Value.absent(),
          Value<String?> customerName = const Value.absent(),
          Value<String?> customerPhone = const Value.absent(),
          Value<String?> deliveryAddress = const Value.absent(),
          Money? deliveryFee,
          Money? subtotal,
          Money? discount,
          Money? grandTotal,
          Money? paidAmount,
          Money? changeAmount,
          String? paymentMethod,
          String? status,
          String? lines,
          Value<String?> createdAt = const Value.absent(),
          Value<String?> syncedAt = const Value.absent(),
          int? rev}) =>
      TicketRow(
        id: id ?? this.id,
        ticketNumber:
            ticketNumber.present ? ticketNumber.value : this.ticketNumber,
        date: date.present ? date.value : this.date,
        dateIso: dateIso.present ? dateIso.value : this.dateIso,
        time: time.present ? time.value : this.time,
        type: type ?? this.type,
        cashier: cashier.present ? cashier.value : this.cashier,
        shiftId: shiftId.present ? shiftId.value : this.shiftId,
        originalTicketId: originalTicketId.present
            ? originalTicketId.value
            : this.originalTicketId,
        customerName:
            customerName.present ? customerName.value : this.customerName,
        customerPhone:
            customerPhone.present ? customerPhone.value : this.customerPhone,
        deliveryAddress: deliveryAddress.present
            ? deliveryAddress.value
            : this.deliveryAddress,
        deliveryFee: deliveryFee ?? this.deliveryFee,
        subtotal: subtotal ?? this.subtotal,
        discount: discount ?? this.discount,
        grandTotal: grandTotal ?? this.grandTotal,
        paidAmount: paidAmount ?? this.paidAmount,
        changeAmount: changeAmount ?? this.changeAmount,
        paymentMethod: paymentMethod ?? this.paymentMethod,
        status: status ?? this.status,
        lines: lines ?? this.lines,
        createdAt: createdAt.present ? createdAt.value : this.createdAt,
        syncedAt: syncedAt.present ? syncedAt.value : this.syncedAt,
        rev: rev ?? this.rev,
      );
  TicketRow copyWithCompanion(PosTicketsCompanion data) {
    return TicketRow(
      id: data.id.present ? data.id.value : this.id,
      ticketNumber: data.ticketNumber.present
          ? data.ticketNumber.value
          : this.ticketNumber,
      date: data.date.present ? data.date.value : this.date,
      dateIso: data.dateIso.present ? data.dateIso.value : this.dateIso,
      time: data.time.present ? data.time.value : this.time,
      type: data.type.present ? data.type.value : this.type,
      cashier: data.cashier.present ? data.cashier.value : this.cashier,
      shiftId: data.shiftId.present ? data.shiftId.value : this.shiftId,
      originalTicketId: data.originalTicketId.present
          ? data.originalTicketId.value
          : this.originalTicketId,
      customerName: data.customerName.present
          ? data.customerName.value
          : this.customerName,
      customerPhone: data.customerPhone.present
          ? data.customerPhone.value
          : this.customerPhone,
      deliveryAddress: data.deliveryAddress.present
          ? data.deliveryAddress.value
          : this.deliveryAddress,
      deliveryFee:
          data.deliveryFee.present ? data.deliveryFee.value : this.deliveryFee,
      subtotal: data.subtotal.present ? data.subtotal.value : this.subtotal,
      discount: data.discount.present ? data.discount.value : this.discount,
      grandTotal:
          data.grandTotal.present ? data.grandTotal.value : this.grandTotal,
      paidAmount:
          data.paidAmount.present ? data.paidAmount.value : this.paidAmount,
      changeAmount: data.changeAmount.present
          ? data.changeAmount.value
          : this.changeAmount,
      paymentMethod: data.paymentMethod.present
          ? data.paymentMethod.value
          : this.paymentMethod,
      status: data.status.present ? data.status.value : this.status,
      lines: data.lines.present ? data.lines.value : this.lines,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      syncedAt: data.syncedAt.present ? data.syncedAt.value : this.syncedAt,
      rev: data.rev.present ? data.rev.value : this.rev,
    );
  }

  @override
  String toString() {
    return (StringBuffer('TicketRow(')
          ..write('id: $id, ')
          ..write('ticketNumber: $ticketNumber, ')
          ..write('date: $date, ')
          ..write('dateIso: $dateIso, ')
          ..write('time: $time, ')
          ..write('type: $type, ')
          ..write('cashier: $cashier, ')
          ..write('shiftId: $shiftId, ')
          ..write('originalTicketId: $originalTicketId, ')
          ..write('customerName: $customerName, ')
          ..write('customerPhone: $customerPhone, ')
          ..write('deliveryAddress: $deliveryAddress, ')
          ..write('deliveryFee: $deliveryFee, ')
          ..write('subtotal: $subtotal, ')
          ..write('discount: $discount, ')
          ..write('grandTotal: $grandTotal, ')
          ..write('paidAmount: $paidAmount, ')
          ..write('changeAmount: $changeAmount, ')
          ..write('paymentMethod: $paymentMethod, ')
          ..write('status: $status, ')
          ..write('lines: $lines, ')
          ..write('createdAt: $createdAt, ')
          ..write('syncedAt: $syncedAt, ')
          ..write('rev: $rev')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hashAll([
        id,
        ticketNumber,
        date,
        dateIso,
        time,
        type,
        cashier,
        shiftId,
        originalTicketId,
        customerName,
        customerPhone,
        deliveryAddress,
        deliveryFee,
        subtotal,
        discount,
        grandTotal,
        paidAmount,
        changeAmount,
        paymentMethod,
        status,
        lines,
        createdAt,
        syncedAt,
        rev
      ]);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is TicketRow &&
          other.id == this.id &&
          other.ticketNumber == this.ticketNumber &&
          other.date == this.date &&
          other.dateIso == this.dateIso &&
          other.time == this.time &&
          other.type == this.type &&
          other.cashier == this.cashier &&
          other.shiftId == this.shiftId &&
          other.originalTicketId == this.originalTicketId &&
          other.customerName == this.customerName &&
          other.customerPhone == this.customerPhone &&
          other.deliveryAddress == this.deliveryAddress &&
          other.deliveryFee == this.deliveryFee &&
          other.subtotal == this.subtotal &&
          other.discount == this.discount &&
          other.grandTotal == this.grandTotal &&
          other.paidAmount == this.paidAmount &&
          other.changeAmount == this.changeAmount &&
          other.paymentMethod == this.paymentMethod &&
          other.status == this.status &&
          other.lines == this.lines &&
          other.createdAt == this.createdAt &&
          other.syncedAt == this.syncedAt &&
          other.rev == this.rev);
}

class PosTicketsCompanion extends UpdateCompanion<TicketRow> {
  final Value<String> id;
  final Value<String?> ticketNumber;
  final Value<String?> date;
  final Value<String?> dateIso;
  final Value<String?> time;
  final Value<String> type;
  final Value<String?> cashier;
  final Value<int?> shiftId;
  final Value<String?> originalTicketId;
  final Value<String?> customerName;
  final Value<String?> customerPhone;
  final Value<String?> deliveryAddress;
  final Value<Money> deliveryFee;
  final Value<Money> subtotal;
  final Value<Money> discount;
  final Value<Money> grandTotal;
  final Value<Money> paidAmount;
  final Value<Money> changeAmount;
  final Value<String> paymentMethod;
  final Value<String> status;
  final Value<String> lines;
  final Value<String?> createdAt;
  final Value<String?> syncedAt;
  final Value<int> rev;
  final Value<int> rowid;
  const PosTicketsCompanion({
    this.id = const Value.absent(),
    this.ticketNumber = const Value.absent(),
    this.date = const Value.absent(),
    this.dateIso = const Value.absent(),
    this.time = const Value.absent(),
    this.type = const Value.absent(),
    this.cashier = const Value.absent(),
    this.shiftId = const Value.absent(),
    this.originalTicketId = const Value.absent(),
    this.customerName = const Value.absent(),
    this.customerPhone = const Value.absent(),
    this.deliveryAddress = const Value.absent(),
    this.deliveryFee = const Value.absent(),
    this.subtotal = const Value.absent(),
    this.discount = const Value.absent(),
    this.grandTotal = const Value.absent(),
    this.paidAmount = const Value.absent(),
    this.changeAmount = const Value.absent(),
    this.paymentMethod = const Value.absent(),
    this.status = const Value.absent(),
    this.lines = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.syncedAt = const Value.absent(),
    this.rev = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PosTicketsCompanion.insert({
    required String id,
    this.ticketNumber = const Value.absent(),
    this.date = const Value.absent(),
    this.dateIso = const Value.absent(),
    this.time = const Value.absent(),
    this.type = const Value.absent(),
    this.cashier = const Value.absent(),
    this.shiftId = const Value.absent(),
    this.originalTicketId = const Value.absent(),
    this.customerName = const Value.absent(),
    this.customerPhone = const Value.absent(),
    this.deliveryAddress = const Value.absent(),
    this.deliveryFee = const Value.absent(),
    this.subtotal = const Value.absent(),
    this.discount = const Value.absent(),
    this.grandTotal = const Value.absent(),
    this.paidAmount = const Value.absent(),
    this.changeAmount = const Value.absent(),
    this.paymentMethod = const Value.absent(),
    this.status = const Value.absent(),
    this.lines = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.syncedAt = const Value.absent(),
    this.rev = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id);
  static Insertable<TicketRow> custom({
    Expression<String>? id,
    Expression<String>? ticketNumber,
    Expression<String>? date,
    Expression<String>? dateIso,
    Expression<String>? time,
    Expression<String>? type,
    Expression<String>? cashier,
    Expression<int>? shiftId,
    Expression<String>? originalTicketId,
    Expression<String>? customerName,
    Expression<String>? customerPhone,
    Expression<String>? deliveryAddress,
    Expression<int>? deliveryFee,
    Expression<int>? subtotal,
    Expression<int>? discount,
    Expression<int>? grandTotal,
    Expression<int>? paidAmount,
    Expression<int>? changeAmount,
    Expression<String>? paymentMethod,
    Expression<String>? status,
    Expression<String>? lines,
    Expression<String>? createdAt,
    Expression<String>? syncedAt,
    Expression<int>? rev,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (ticketNumber != null) 'ticket_number': ticketNumber,
      if (date != null) 'date': date,
      if (dateIso != null) 'date_iso': dateIso,
      if (time != null) 'time': time,
      if (type != null) 'type': type,
      if (cashier != null) 'cashier': cashier,
      if (shiftId != null) 'shift_id': shiftId,
      if (originalTicketId != null) 'original_ticket_id': originalTicketId,
      if (customerName != null) 'customer_name': customerName,
      if (customerPhone != null) 'customer_phone': customerPhone,
      if (deliveryAddress != null) 'delivery_address': deliveryAddress,
      if (deliveryFee != null) 'delivery_fee': deliveryFee,
      if (subtotal != null) 'subtotal': subtotal,
      if (discount != null) 'discount': discount,
      if (grandTotal != null) 'grand_total': grandTotal,
      if (paidAmount != null) 'paid_amount': paidAmount,
      if (changeAmount != null) 'change_amount': changeAmount,
      if (paymentMethod != null) 'payment_method': paymentMethod,
      if (status != null) 'status': status,
      if (lines != null) 'lines': lines,
      if (createdAt != null) 'created_at': createdAt,
      if (syncedAt != null) 'synced_at': syncedAt,
      if (rev != null) 'rev': rev,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PosTicketsCompanion copyWith(
      {Value<String>? id,
      Value<String?>? ticketNumber,
      Value<String?>? date,
      Value<String?>? dateIso,
      Value<String?>? time,
      Value<String>? type,
      Value<String?>? cashier,
      Value<int?>? shiftId,
      Value<String?>? originalTicketId,
      Value<String?>? customerName,
      Value<String?>? customerPhone,
      Value<String?>? deliveryAddress,
      Value<Money>? deliveryFee,
      Value<Money>? subtotal,
      Value<Money>? discount,
      Value<Money>? grandTotal,
      Value<Money>? paidAmount,
      Value<Money>? changeAmount,
      Value<String>? paymentMethod,
      Value<String>? status,
      Value<String>? lines,
      Value<String?>? createdAt,
      Value<String?>? syncedAt,
      Value<int>? rev,
      Value<int>? rowid}) {
    return PosTicketsCompanion(
      id: id ?? this.id,
      ticketNumber: ticketNumber ?? this.ticketNumber,
      date: date ?? this.date,
      dateIso: dateIso ?? this.dateIso,
      time: time ?? this.time,
      type: type ?? this.type,
      cashier: cashier ?? this.cashier,
      shiftId: shiftId ?? this.shiftId,
      originalTicketId: originalTicketId ?? this.originalTicketId,
      customerName: customerName ?? this.customerName,
      customerPhone: customerPhone ?? this.customerPhone,
      deliveryAddress: deliveryAddress ?? this.deliveryAddress,
      deliveryFee: deliveryFee ?? this.deliveryFee,
      subtotal: subtotal ?? this.subtotal,
      discount: discount ?? this.discount,
      grandTotal: grandTotal ?? this.grandTotal,
      paidAmount: paidAmount ?? this.paidAmount,
      changeAmount: changeAmount ?? this.changeAmount,
      paymentMethod: paymentMethod ?? this.paymentMethod,
      status: status ?? this.status,
      lines: lines ?? this.lines,
      createdAt: createdAt ?? this.createdAt,
      syncedAt: syncedAt ?? this.syncedAt,
      rev: rev ?? this.rev,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (ticketNumber.present) {
      map['ticket_number'] = Variable<String>(ticketNumber.value);
    }
    if (date.present) {
      map['date'] = Variable<String>(date.value);
    }
    if (dateIso.present) {
      map['date_iso'] = Variable<String>(dateIso.value);
    }
    if (time.present) {
      map['time'] = Variable<String>(time.value);
    }
    if (type.present) {
      map['type'] = Variable<String>(type.value);
    }
    if (cashier.present) {
      map['cashier'] = Variable<String>(cashier.value);
    }
    if (shiftId.present) {
      map['shift_id'] = Variable<int>(shiftId.value);
    }
    if (originalTicketId.present) {
      map['original_ticket_id'] = Variable<String>(originalTicketId.value);
    }
    if (customerName.present) {
      map['customer_name'] = Variable<String>(customerName.value);
    }
    if (customerPhone.present) {
      map['customer_phone'] = Variable<String>(customerPhone.value);
    }
    if (deliveryAddress.present) {
      map['delivery_address'] = Variable<String>(deliveryAddress.value);
    }
    if (deliveryFee.present) {
      map['delivery_fee'] = Variable<int>(
          $PosTicketsTable.$converterdeliveryFee.toSql(deliveryFee.value));
    }
    if (subtotal.present) {
      map['subtotal'] = Variable<int>(
          $PosTicketsTable.$convertersubtotal.toSql(subtotal.value));
    }
    if (discount.present) {
      map['discount'] = Variable<int>(
          $PosTicketsTable.$converterdiscount.toSql(discount.value));
    }
    if (grandTotal.present) {
      map['grand_total'] = Variable<int>(
          $PosTicketsTable.$convertergrandTotal.toSql(grandTotal.value));
    }
    if (paidAmount.present) {
      map['paid_amount'] = Variable<int>(
          $PosTicketsTable.$converterpaidAmount.toSql(paidAmount.value));
    }
    if (changeAmount.present) {
      map['change_amount'] = Variable<int>(
          $PosTicketsTable.$converterchangeAmount.toSql(changeAmount.value));
    }
    if (paymentMethod.present) {
      map['payment_method'] = Variable<String>(paymentMethod.value);
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (lines.present) {
      map['lines'] = Variable<String>(lines.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<String>(createdAt.value);
    }
    if (syncedAt.present) {
      map['synced_at'] = Variable<String>(syncedAt.value);
    }
    if (rev.present) {
      map['rev'] = Variable<int>(rev.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PosTicketsCompanion(')
          ..write('id: $id, ')
          ..write('ticketNumber: $ticketNumber, ')
          ..write('date: $date, ')
          ..write('dateIso: $dateIso, ')
          ..write('time: $time, ')
          ..write('type: $type, ')
          ..write('cashier: $cashier, ')
          ..write('shiftId: $shiftId, ')
          ..write('originalTicketId: $originalTicketId, ')
          ..write('customerName: $customerName, ')
          ..write('customerPhone: $customerPhone, ')
          ..write('deliveryAddress: $deliveryAddress, ')
          ..write('deliveryFee: $deliveryFee, ')
          ..write('subtotal: $subtotal, ')
          ..write('discount: $discount, ')
          ..write('grandTotal: $grandTotal, ')
          ..write('paidAmount: $paidAmount, ')
          ..write('changeAmount: $changeAmount, ')
          ..write('paymentMethod: $paymentMethod, ')
          ..write('status: $status, ')
          ..write('lines: $lines, ')
          ..write('createdAt: $createdAt, ')
          ..write('syncedAt: $syncedAt, ')
          ..write('rev: $rev, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $PurchaseInvoicesTable extends PurchaseInvoices
    with TableInfo<$PurchaseInvoicesTable, PurchaseRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $PurchaseInvoicesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _invoiceNumberMeta =
      const VerificationMeta('invoiceNumber');
  @override
  late final GeneratedColumn<String> invoiceNumber = GeneratedColumn<String>(
      'invoice_number', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _vendorIdMeta =
      const VerificationMeta('vendorId');
  @override
  late final GeneratedColumn<int> vendorId = GeneratedColumn<int>(
      'vendor_id', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _vendorNameMeta =
      const VerificationMeta('vendorName');
  @override
  late final GeneratedColumn<String> vendorName = GeneratedColumn<String>(
      'vendor_name', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _vendorPhoneMeta =
      const VerificationMeta('vendorPhone');
  @override
  late final GeneratedColumn<String> vendorPhone = GeneratedColumn<String>(
      'vendor_phone', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _dateMeta = const VerificationMeta('date');
  @override
  late final GeneratedColumn<String> date = GeneratedColumn<String>(
      'date', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _dateIsoMeta =
      const VerificationMeta('dateIso');
  @override
  late final GeneratedColumn<String> dateIso = GeneratedColumn<String>(
      'date_iso', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _timeMeta = const VerificationMeta('time');
  @override
  late final GeneratedColumn<String> time = GeneratedColumn<String>(
      'time', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  @override
  late final GeneratedColumnWithTypeConverter<Money, int> subtotal =
      GeneratedColumn<int>('subtotal', aliasedName, false,
              type: DriftSqlType.int,
              requiredDuringInsert: false,
              defaultValue: const Constant(0))
          .withConverter<Money>($PurchaseInvoicesTable.$convertersubtotal);
  @override
  late final GeneratedColumnWithTypeConverter<Money, int> taxAmount =
      GeneratedColumn<int>('tax_amount', aliasedName, false,
              type: DriftSqlType.int,
              requiredDuringInsert: false,
              defaultValue: const Constant(0))
          .withConverter<Money>($PurchaseInvoicesTable.$convertertaxAmount);
  @override
  late final GeneratedColumnWithTypeConverter<Money, int> discountAmount =
      GeneratedColumn<int>('discount_amount', aliasedName, false,
              type: DriftSqlType.int,
              requiredDuringInsert: false,
              defaultValue: const Constant(0))
          .withConverter<Money>(
              $PurchaseInvoicesTable.$converterdiscountAmount);
  @override
  late final GeneratedColumnWithTypeConverter<Money, int> grandTotal =
      GeneratedColumn<int>('grand_total', aliasedName, false,
              type: DriftSqlType.int,
              requiredDuringInsert: false,
              defaultValue: const Constant(0))
          .withConverter<Money>($PurchaseInvoicesTable.$convertergrandTotal);
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
      'status', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('received'));
  static const VerificationMeta _isReturnedMeta =
      const VerificationMeta('isReturned');
  @override
  late final GeneratedColumn<bool> isReturned = GeneratedColumn<bool>(
      'is_returned', aliasedName, false,
      type: DriftSqlType.bool,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('CHECK ("is_returned" IN (0, 1))'),
      defaultValue: const Constant(false));
  static const VerificationMeta _linesMeta = const VerificationMeta('lines');
  @override
  late final GeneratedColumn<String> lines = GeneratedColumn<String>(
      'lines', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('[]'));
  static const VerificationMeta _notesMeta = const VerificationMeta('notes');
  @override
  late final GeneratedColumn<String> notes = GeneratedColumn<String>(
      'notes', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<String> createdAt = GeneratedColumn<String>(
      'created_at', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _syncedAtMeta =
      const VerificationMeta('syncedAt');
  @override
  late final GeneratedColumn<String> syncedAt = GeneratedColumn<String>(
      'synced_at', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _revMeta = const VerificationMeta('rev');
  @override
  late final GeneratedColumn<int> rev = GeneratedColumn<int>(
      'rev', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(1));
  @override
  List<GeneratedColumn> get $columns => [
        id,
        invoiceNumber,
        vendorId,
        vendorName,
        vendorPhone,
        date,
        dateIso,
        time,
        subtotal,
        taxAmount,
        discountAmount,
        grandTotal,
        status,
        isReturned,
        lines,
        notes,
        createdAt,
        syncedAt,
        rev
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'purchase_invoices';
  @override
  VerificationContext validateIntegrity(Insertable<PurchaseRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('invoice_number')) {
      context.handle(
          _invoiceNumberMeta,
          invoiceNumber.isAcceptableOrUnknown(
              data['invoice_number']!, _invoiceNumberMeta));
    }
    if (data.containsKey('vendor_id')) {
      context.handle(_vendorIdMeta,
          vendorId.isAcceptableOrUnknown(data['vendor_id']!, _vendorIdMeta));
    }
    if (data.containsKey('vendor_name')) {
      context.handle(
          _vendorNameMeta,
          vendorName.isAcceptableOrUnknown(
              data['vendor_name']!, _vendorNameMeta));
    }
    if (data.containsKey('vendor_phone')) {
      context.handle(
          _vendorPhoneMeta,
          vendorPhone.isAcceptableOrUnknown(
              data['vendor_phone']!, _vendorPhoneMeta));
    }
    if (data.containsKey('date')) {
      context.handle(
          _dateMeta, date.isAcceptableOrUnknown(data['date']!, _dateMeta));
    }
    if (data.containsKey('date_iso')) {
      context.handle(_dateIsoMeta,
          dateIso.isAcceptableOrUnknown(data['date_iso']!, _dateIsoMeta));
    }
    if (data.containsKey('time')) {
      context.handle(
          _timeMeta, time.isAcceptableOrUnknown(data['time']!, _timeMeta));
    }
    if (data.containsKey('status')) {
      context.handle(_statusMeta,
          status.isAcceptableOrUnknown(data['status']!, _statusMeta));
    }
    if (data.containsKey('is_returned')) {
      context.handle(
          _isReturnedMeta,
          isReturned.isAcceptableOrUnknown(
              data['is_returned']!, _isReturnedMeta));
    }
    if (data.containsKey('lines')) {
      context.handle(
          _linesMeta, lines.isAcceptableOrUnknown(data['lines']!, _linesMeta));
    }
    if (data.containsKey('notes')) {
      context.handle(
          _notesMeta, notes.isAcceptableOrUnknown(data['notes']!, _notesMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    }
    if (data.containsKey('synced_at')) {
      context.handle(_syncedAtMeta,
          syncedAt.isAcceptableOrUnknown(data['synced_at']!, _syncedAtMeta));
    }
    if (data.containsKey('rev')) {
      context.handle(
          _revMeta, rev.isAcceptableOrUnknown(data['rev']!, _revMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  PurchaseRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return PurchaseRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      invoiceNumber: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}invoice_number']),
      vendorId: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}vendor_id']),
      vendorName: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}vendor_name']),
      vendorPhone: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}vendor_phone']),
      date: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}date']),
      dateIso: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}date_iso']),
      time: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}time']),
      subtotal: $PurchaseInvoicesTable.$convertersubtotal.fromSql(
          attachedDatabase.typeMapping
              .read(DriftSqlType.int, data['${effectivePrefix}subtotal'])!),
      taxAmount: $PurchaseInvoicesTable.$convertertaxAmount.fromSql(
          attachedDatabase.typeMapping
              .read(DriftSqlType.int, data['${effectivePrefix}tax_amount'])!),
      discountAmount: $PurchaseInvoicesTable.$converterdiscountAmount.fromSql(
          attachedDatabase.typeMapping.read(
              DriftSqlType.int, data['${effectivePrefix}discount_amount'])!),
      grandTotal: $PurchaseInvoicesTable.$convertergrandTotal.fromSql(
          attachedDatabase.typeMapping
              .read(DriftSqlType.int, data['${effectivePrefix}grand_total'])!),
      status: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}status'])!,
      isReturned: attachedDatabase.typeMapping
          .read(DriftSqlType.bool, data['${effectivePrefix}is_returned'])!,
      lines: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}lines'])!,
      notes: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}notes']),
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}created_at']),
      syncedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}synced_at']),
      rev: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}rev'])!,
    );
  }

  @override
  $PurchaseInvoicesTable createAlias(String alias) {
    return $PurchaseInvoicesTable(attachedDatabase, alias);
  }

  static TypeConverter<Money, int> $convertersubtotal = const MoneyConverter();
  static TypeConverter<Money, int> $convertertaxAmount = const MoneyConverter();
  static TypeConverter<Money, int> $converterdiscountAmount =
      const MoneyConverter();
  static TypeConverter<Money, int> $convertergrandTotal =
      const MoneyConverter();
}

class PurchaseRow extends DataClass implements Insertable<PurchaseRow> {
  final String id;
  final String? invoiceNumber;
  final int? vendorId;
  final String? vendorName;
  final String? vendorPhone;
  final String? date;
  final String? dateIso;
  final String? time;
  final Money subtotal;
  final Money taxAmount;
  final Money discountAmount;
  final Money grandTotal;
  final String status;
  final bool isReturned;
  final String lines;
  final String? notes;
  final String? createdAt;
  final String? syncedAt;
  final int rev;
  const PurchaseRow(
      {required this.id,
      this.invoiceNumber,
      this.vendorId,
      this.vendorName,
      this.vendorPhone,
      this.date,
      this.dateIso,
      this.time,
      required this.subtotal,
      required this.taxAmount,
      required this.discountAmount,
      required this.grandTotal,
      required this.status,
      required this.isReturned,
      required this.lines,
      this.notes,
      this.createdAt,
      this.syncedAt,
      required this.rev});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || invoiceNumber != null) {
      map['invoice_number'] = Variable<String>(invoiceNumber);
    }
    if (!nullToAbsent || vendorId != null) {
      map['vendor_id'] = Variable<int>(vendorId);
    }
    if (!nullToAbsent || vendorName != null) {
      map['vendor_name'] = Variable<String>(vendorName);
    }
    if (!nullToAbsent || vendorPhone != null) {
      map['vendor_phone'] = Variable<String>(vendorPhone);
    }
    if (!nullToAbsent || date != null) {
      map['date'] = Variable<String>(date);
    }
    if (!nullToAbsent || dateIso != null) {
      map['date_iso'] = Variable<String>(dateIso);
    }
    if (!nullToAbsent || time != null) {
      map['time'] = Variable<String>(time);
    }
    {
      map['subtotal'] = Variable<int>(
          $PurchaseInvoicesTable.$convertersubtotal.toSql(subtotal));
    }
    {
      map['tax_amount'] = Variable<int>(
          $PurchaseInvoicesTable.$convertertaxAmount.toSql(taxAmount));
    }
    {
      map['discount_amount'] = Variable<int>($PurchaseInvoicesTable
          .$converterdiscountAmount
          .toSql(discountAmount));
    }
    {
      map['grand_total'] = Variable<int>(
          $PurchaseInvoicesTable.$convertergrandTotal.toSql(grandTotal));
    }
    map['status'] = Variable<String>(status);
    map['is_returned'] = Variable<bool>(isReturned);
    map['lines'] = Variable<String>(lines);
    if (!nullToAbsent || notes != null) {
      map['notes'] = Variable<String>(notes);
    }
    if (!nullToAbsent || createdAt != null) {
      map['created_at'] = Variable<String>(createdAt);
    }
    if (!nullToAbsent || syncedAt != null) {
      map['synced_at'] = Variable<String>(syncedAt);
    }
    map['rev'] = Variable<int>(rev);
    return map;
  }

  PurchaseInvoicesCompanion toCompanion(bool nullToAbsent) {
    return PurchaseInvoicesCompanion(
      id: Value(id),
      invoiceNumber: invoiceNumber == null && nullToAbsent
          ? const Value.absent()
          : Value(invoiceNumber),
      vendorId: vendorId == null && nullToAbsent
          ? const Value.absent()
          : Value(vendorId),
      vendorName: vendorName == null && nullToAbsent
          ? const Value.absent()
          : Value(vendorName),
      vendorPhone: vendorPhone == null && nullToAbsent
          ? const Value.absent()
          : Value(vendorPhone),
      date: date == null && nullToAbsent ? const Value.absent() : Value(date),
      dateIso: dateIso == null && nullToAbsent
          ? const Value.absent()
          : Value(dateIso),
      time: time == null && nullToAbsent ? const Value.absent() : Value(time),
      subtotal: Value(subtotal),
      taxAmount: Value(taxAmount),
      discountAmount: Value(discountAmount),
      grandTotal: Value(grandTotal),
      status: Value(status),
      isReturned: Value(isReturned),
      lines: Value(lines),
      notes:
          notes == null && nullToAbsent ? const Value.absent() : Value(notes),
      createdAt: createdAt == null && nullToAbsent
          ? const Value.absent()
          : Value(createdAt),
      syncedAt: syncedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(syncedAt),
      rev: Value(rev),
    );
  }

  factory PurchaseRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return PurchaseRow(
      id: serializer.fromJson<String>(json['id']),
      invoiceNumber: serializer.fromJson<String?>(json['invoiceNumber']),
      vendorId: serializer.fromJson<int?>(json['vendorId']),
      vendorName: serializer.fromJson<String?>(json['vendorName']),
      vendorPhone: serializer.fromJson<String?>(json['vendorPhone']),
      date: serializer.fromJson<String?>(json['date']),
      dateIso: serializer.fromJson<String?>(json['dateIso']),
      time: serializer.fromJson<String?>(json['time']),
      subtotal: serializer.fromJson<Money>(json['subtotal']),
      taxAmount: serializer.fromJson<Money>(json['taxAmount']),
      discountAmount: serializer.fromJson<Money>(json['discountAmount']),
      grandTotal: serializer.fromJson<Money>(json['grandTotal']),
      status: serializer.fromJson<String>(json['status']),
      isReturned: serializer.fromJson<bool>(json['isReturned']),
      lines: serializer.fromJson<String>(json['lines']),
      notes: serializer.fromJson<String?>(json['notes']),
      createdAt: serializer.fromJson<String?>(json['createdAt']),
      syncedAt: serializer.fromJson<String?>(json['syncedAt']),
      rev: serializer.fromJson<int>(json['rev']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'invoiceNumber': serializer.toJson<String?>(invoiceNumber),
      'vendorId': serializer.toJson<int?>(vendorId),
      'vendorName': serializer.toJson<String?>(vendorName),
      'vendorPhone': serializer.toJson<String?>(vendorPhone),
      'date': serializer.toJson<String?>(date),
      'dateIso': serializer.toJson<String?>(dateIso),
      'time': serializer.toJson<String?>(time),
      'subtotal': serializer.toJson<Money>(subtotal),
      'taxAmount': serializer.toJson<Money>(taxAmount),
      'discountAmount': serializer.toJson<Money>(discountAmount),
      'grandTotal': serializer.toJson<Money>(grandTotal),
      'status': serializer.toJson<String>(status),
      'isReturned': serializer.toJson<bool>(isReturned),
      'lines': serializer.toJson<String>(lines),
      'notes': serializer.toJson<String?>(notes),
      'createdAt': serializer.toJson<String?>(createdAt),
      'syncedAt': serializer.toJson<String?>(syncedAt),
      'rev': serializer.toJson<int>(rev),
    };
  }

  PurchaseRow copyWith(
          {String? id,
          Value<String?> invoiceNumber = const Value.absent(),
          Value<int?> vendorId = const Value.absent(),
          Value<String?> vendorName = const Value.absent(),
          Value<String?> vendorPhone = const Value.absent(),
          Value<String?> date = const Value.absent(),
          Value<String?> dateIso = const Value.absent(),
          Value<String?> time = const Value.absent(),
          Money? subtotal,
          Money? taxAmount,
          Money? discountAmount,
          Money? grandTotal,
          String? status,
          bool? isReturned,
          String? lines,
          Value<String?> notes = const Value.absent(),
          Value<String?> createdAt = const Value.absent(),
          Value<String?> syncedAt = const Value.absent(),
          int? rev}) =>
      PurchaseRow(
        id: id ?? this.id,
        invoiceNumber:
            invoiceNumber.present ? invoiceNumber.value : this.invoiceNumber,
        vendorId: vendorId.present ? vendorId.value : this.vendorId,
        vendorName: vendorName.present ? vendorName.value : this.vendorName,
        vendorPhone: vendorPhone.present ? vendorPhone.value : this.vendorPhone,
        date: date.present ? date.value : this.date,
        dateIso: dateIso.present ? dateIso.value : this.dateIso,
        time: time.present ? time.value : this.time,
        subtotal: subtotal ?? this.subtotal,
        taxAmount: taxAmount ?? this.taxAmount,
        discountAmount: discountAmount ?? this.discountAmount,
        grandTotal: grandTotal ?? this.grandTotal,
        status: status ?? this.status,
        isReturned: isReturned ?? this.isReturned,
        lines: lines ?? this.lines,
        notes: notes.present ? notes.value : this.notes,
        createdAt: createdAt.present ? createdAt.value : this.createdAt,
        syncedAt: syncedAt.present ? syncedAt.value : this.syncedAt,
        rev: rev ?? this.rev,
      );
  PurchaseRow copyWithCompanion(PurchaseInvoicesCompanion data) {
    return PurchaseRow(
      id: data.id.present ? data.id.value : this.id,
      invoiceNumber: data.invoiceNumber.present
          ? data.invoiceNumber.value
          : this.invoiceNumber,
      vendorId: data.vendorId.present ? data.vendorId.value : this.vendorId,
      vendorName:
          data.vendorName.present ? data.vendorName.value : this.vendorName,
      vendorPhone:
          data.vendorPhone.present ? data.vendorPhone.value : this.vendorPhone,
      date: data.date.present ? data.date.value : this.date,
      dateIso: data.dateIso.present ? data.dateIso.value : this.dateIso,
      time: data.time.present ? data.time.value : this.time,
      subtotal: data.subtotal.present ? data.subtotal.value : this.subtotal,
      taxAmount: data.taxAmount.present ? data.taxAmount.value : this.taxAmount,
      discountAmount: data.discountAmount.present
          ? data.discountAmount.value
          : this.discountAmount,
      grandTotal:
          data.grandTotal.present ? data.grandTotal.value : this.grandTotal,
      status: data.status.present ? data.status.value : this.status,
      isReturned:
          data.isReturned.present ? data.isReturned.value : this.isReturned,
      lines: data.lines.present ? data.lines.value : this.lines,
      notes: data.notes.present ? data.notes.value : this.notes,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      syncedAt: data.syncedAt.present ? data.syncedAt.value : this.syncedAt,
      rev: data.rev.present ? data.rev.value : this.rev,
    );
  }

  @override
  String toString() {
    return (StringBuffer('PurchaseRow(')
          ..write('id: $id, ')
          ..write('invoiceNumber: $invoiceNumber, ')
          ..write('vendorId: $vendorId, ')
          ..write('vendorName: $vendorName, ')
          ..write('vendorPhone: $vendorPhone, ')
          ..write('date: $date, ')
          ..write('dateIso: $dateIso, ')
          ..write('time: $time, ')
          ..write('subtotal: $subtotal, ')
          ..write('taxAmount: $taxAmount, ')
          ..write('discountAmount: $discountAmount, ')
          ..write('grandTotal: $grandTotal, ')
          ..write('status: $status, ')
          ..write('isReturned: $isReturned, ')
          ..write('lines: $lines, ')
          ..write('notes: $notes, ')
          ..write('createdAt: $createdAt, ')
          ..write('syncedAt: $syncedAt, ')
          ..write('rev: $rev')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id,
      invoiceNumber,
      vendorId,
      vendorName,
      vendorPhone,
      date,
      dateIso,
      time,
      subtotal,
      taxAmount,
      discountAmount,
      grandTotal,
      status,
      isReturned,
      lines,
      notes,
      createdAt,
      syncedAt,
      rev);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is PurchaseRow &&
          other.id == this.id &&
          other.invoiceNumber == this.invoiceNumber &&
          other.vendorId == this.vendorId &&
          other.vendorName == this.vendorName &&
          other.vendorPhone == this.vendorPhone &&
          other.date == this.date &&
          other.dateIso == this.dateIso &&
          other.time == this.time &&
          other.subtotal == this.subtotal &&
          other.taxAmount == this.taxAmount &&
          other.discountAmount == this.discountAmount &&
          other.grandTotal == this.grandTotal &&
          other.status == this.status &&
          other.isReturned == this.isReturned &&
          other.lines == this.lines &&
          other.notes == this.notes &&
          other.createdAt == this.createdAt &&
          other.syncedAt == this.syncedAt &&
          other.rev == this.rev);
}

class PurchaseInvoicesCompanion extends UpdateCompanion<PurchaseRow> {
  final Value<String> id;
  final Value<String?> invoiceNumber;
  final Value<int?> vendorId;
  final Value<String?> vendorName;
  final Value<String?> vendorPhone;
  final Value<String?> date;
  final Value<String?> dateIso;
  final Value<String?> time;
  final Value<Money> subtotal;
  final Value<Money> taxAmount;
  final Value<Money> discountAmount;
  final Value<Money> grandTotal;
  final Value<String> status;
  final Value<bool> isReturned;
  final Value<String> lines;
  final Value<String?> notes;
  final Value<String?> createdAt;
  final Value<String?> syncedAt;
  final Value<int> rev;
  final Value<int> rowid;
  const PurchaseInvoicesCompanion({
    this.id = const Value.absent(),
    this.invoiceNumber = const Value.absent(),
    this.vendorId = const Value.absent(),
    this.vendorName = const Value.absent(),
    this.vendorPhone = const Value.absent(),
    this.date = const Value.absent(),
    this.dateIso = const Value.absent(),
    this.time = const Value.absent(),
    this.subtotal = const Value.absent(),
    this.taxAmount = const Value.absent(),
    this.discountAmount = const Value.absent(),
    this.grandTotal = const Value.absent(),
    this.status = const Value.absent(),
    this.isReturned = const Value.absent(),
    this.lines = const Value.absent(),
    this.notes = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.syncedAt = const Value.absent(),
    this.rev = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  PurchaseInvoicesCompanion.insert({
    required String id,
    this.invoiceNumber = const Value.absent(),
    this.vendorId = const Value.absent(),
    this.vendorName = const Value.absent(),
    this.vendorPhone = const Value.absent(),
    this.date = const Value.absent(),
    this.dateIso = const Value.absent(),
    this.time = const Value.absent(),
    this.subtotal = const Value.absent(),
    this.taxAmount = const Value.absent(),
    this.discountAmount = const Value.absent(),
    this.grandTotal = const Value.absent(),
    this.status = const Value.absent(),
    this.isReturned = const Value.absent(),
    this.lines = const Value.absent(),
    this.notes = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.syncedAt = const Value.absent(),
    this.rev = const Value.absent(),
    this.rowid = const Value.absent(),
  }) : id = Value(id);
  static Insertable<PurchaseRow> custom({
    Expression<String>? id,
    Expression<String>? invoiceNumber,
    Expression<int>? vendorId,
    Expression<String>? vendorName,
    Expression<String>? vendorPhone,
    Expression<String>? date,
    Expression<String>? dateIso,
    Expression<String>? time,
    Expression<int>? subtotal,
    Expression<int>? taxAmount,
    Expression<int>? discountAmount,
    Expression<int>? grandTotal,
    Expression<String>? status,
    Expression<bool>? isReturned,
    Expression<String>? lines,
    Expression<String>? notes,
    Expression<String>? createdAt,
    Expression<String>? syncedAt,
    Expression<int>? rev,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (invoiceNumber != null) 'invoice_number': invoiceNumber,
      if (vendorId != null) 'vendor_id': vendorId,
      if (vendorName != null) 'vendor_name': vendorName,
      if (vendorPhone != null) 'vendor_phone': vendorPhone,
      if (date != null) 'date': date,
      if (dateIso != null) 'date_iso': dateIso,
      if (time != null) 'time': time,
      if (subtotal != null) 'subtotal': subtotal,
      if (taxAmount != null) 'tax_amount': taxAmount,
      if (discountAmount != null) 'discount_amount': discountAmount,
      if (grandTotal != null) 'grand_total': grandTotal,
      if (status != null) 'status': status,
      if (isReturned != null) 'is_returned': isReturned,
      if (lines != null) 'lines': lines,
      if (notes != null) 'notes': notes,
      if (createdAt != null) 'created_at': createdAt,
      if (syncedAt != null) 'synced_at': syncedAt,
      if (rev != null) 'rev': rev,
      if (rowid != null) 'rowid': rowid,
    });
  }

  PurchaseInvoicesCompanion copyWith(
      {Value<String>? id,
      Value<String?>? invoiceNumber,
      Value<int?>? vendorId,
      Value<String?>? vendorName,
      Value<String?>? vendorPhone,
      Value<String?>? date,
      Value<String?>? dateIso,
      Value<String?>? time,
      Value<Money>? subtotal,
      Value<Money>? taxAmount,
      Value<Money>? discountAmount,
      Value<Money>? grandTotal,
      Value<String>? status,
      Value<bool>? isReturned,
      Value<String>? lines,
      Value<String?>? notes,
      Value<String?>? createdAt,
      Value<String?>? syncedAt,
      Value<int>? rev,
      Value<int>? rowid}) {
    return PurchaseInvoicesCompanion(
      id: id ?? this.id,
      invoiceNumber: invoiceNumber ?? this.invoiceNumber,
      vendorId: vendorId ?? this.vendorId,
      vendorName: vendorName ?? this.vendorName,
      vendorPhone: vendorPhone ?? this.vendorPhone,
      date: date ?? this.date,
      dateIso: dateIso ?? this.dateIso,
      time: time ?? this.time,
      subtotal: subtotal ?? this.subtotal,
      taxAmount: taxAmount ?? this.taxAmount,
      discountAmount: discountAmount ?? this.discountAmount,
      grandTotal: grandTotal ?? this.grandTotal,
      status: status ?? this.status,
      isReturned: isReturned ?? this.isReturned,
      lines: lines ?? this.lines,
      notes: notes ?? this.notes,
      createdAt: createdAt ?? this.createdAt,
      syncedAt: syncedAt ?? this.syncedAt,
      rev: rev ?? this.rev,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (invoiceNumber.present) {
      map['invoice_number'] = Variable<String>(invoiceNumber.value);
    }
    if (vendorId.present) {
      map['vendor_id'] = Variable<int>(vendorId.value);
    }
    if (vendorName.present) {
      map['vendor_name'] = Variable<String>(vendorName.value);
    }
    if (vendorPhone.present) {
      map['vendor_phone'] = Variable<String>(vendorPhone.value);
    }
    if (date.present) {
      map['date'] = Variable<String>(date.value);
    }
    if (dateIso.present) {
      map['date_iso'] = Variable<String>(dateIso.value);
    }
    if (time.present) {
      map['time'] = Variable<String>(time.value);
    }
    if (subtotal.present) {
      map['subtotal'] = Variable<int>(
          $PurchaseInvoicesTable.$convertersubtotal.toSql(subtotal.value));
    }
    if (taxAmount.present) {
      map['tax_amount'] = Variable<int>(
          $PurchaseInvoicesTable.$convertertaxAmount.toSql(taxAmount.value));
    }
    if (discountAmount.present) {
      map['discount_amount'] = Variable<int>($PurchaseInvoicesTable
          .$converterdiscountAmount
          .toSql(discountAmount.value));
    }
    if (grandTotal.present) {
      map['grand_total'] = Variable<int>(
          $PurchaseInvoicesTable.$convertergrandTotal.toSql(grandTotal.value));
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (isReturned.present) {
      map['is_returned'] = Variable<bool>(isReturned.value);
    }
    if (lines.present) {
      map['lines'] = Variable<String>(lines.value);
    }
    if (notes.present) {
      map['notes'] = Variable<String>(notes.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<String>(createdAt.value);
    }
    if (syncedAt.present) {
      map['synced_at'] = Variable<String>(syncedAt.value);
    }
    if (rev.present) {
      map['rev'] = Variable<int>(rev.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('PurchaseInvoicesCompanion(')
          ..write('id: $id, ')
          ..write('invoiceNumber: $invoiceNumber, ')
          ..write('vendorId: $vendorId, ')
          ..write('vendorName: $vendorName, ')
          ..write('vendorPhone: $vendorPhone, ')
          ..write('date: $date, ')
          ..write('dateIso: $dateIso, ')
          ..write('time: $time, ')
          ..write('subtotal: $subtotal, ')
          ..write('taxAmount: $taxAmount, ')
          ..write('discountAmount: $discountAmount, ')
          ..write('grandTotal: $grandTotal, ')
          ..write('status: $status, ')
          ..write('isReturned: $isReturned, ')
          ..write('lines: $lines, ')
          ..write('notes: $notes, ')
          ..write('createdAt: $createdAt, ')
          ..write('syncedAt: $syncedAt, ')
          ..write('rev: $rev, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ShiftsTable extends Shifts with TableInfo<$ShiftsTable, ShiftRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ShiftsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _shiftNumberMeta =
      const VerificationMeta('shiftNumber');
  @override
  late final GeneratedColumn<int> shiftNumber = GeneratedColumn<int>(
      'shift_number', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _cashierNameMeta =
      const VerificationMeta('cashierName');
  @override
  late final GeneratedColumn<String> cashierName = GeneratedColumn<String>(
      'cashier_name', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _startTimeMeta =
      const VerificationMeta('startTime');
  @override
  late final GeneratedColumn<String> startTime = GeneratedColumn<String>(
      'start_time', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _endTimeMeta =
      const VerificationMeta('endTime');
  @override
  late final GeneratedColumn<String> endTime = GeneratedColumn<String>(
      'end_time', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  @override
  late final GeneratedColumnWithTypeConverter<Money, int> openingBalance =
      GeneratedColumn<int>('opening_balance', aliasedName, false,
              type: DriftSqlType.int,
              requiredDuringInsert: false,
              defaultValue: const Constant(0))
          .withConverter<Money>($ShiftsTable.$converteropeningBalance);
  @override
  late final GeneratedColumnWithTypeConverter<Money?, int> closingBalance =
      GeneratedColumn<int>('closing_balance', aliasedName, true,
              type: DriftSqlType.int, requiredDuringInsert: false)
          .withConverter<Money?>($ShiftsTable.$converterclosingBalancen);
  @override
  late final GeneratedColumnWithTypeConverter<Money, int> totalSales =
      GeneratedColumn<int>('total_sales', aliasedName, false,
              type: DriftSqlType.int,
              requiredDuringInsert: false,
              defaultValue: const Constant(0))
          .withConverter<Money>($ShiftsTable.$convertertotalSales);
  static const VerificationMeta _statusMeta = const VerificationMeta('status');
  @override
  late final GeneratedColumn<String> status = GeneratedColumn<String>(
      'status', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('open'));
  static const VerificationMeta _dateMeta = const VerificationMeta('date');
  @override
  late final GeneratedColumn<String> date = GeneratedColumn<String>(
      'date', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  @override
  late final GeneratedColumnWithTypeConverter<Money, int> totalReturns =
      GeneratedColumn<int>('total_returns', aliasedName, false,
              type: DriftSqlType.int,
              requiredDuringInsert: false,
              defaultValue: const Constant(0))
          .withConverter<Money>($ShiftsTable.$convertertotalReturns);
  @override
  late final GeneratedColumnWithTypeConverter<Money, int> totalExpenses =
      GeneratedColumn<int>('total_expenses', aliasedName, false,
              type: DriftSqlType.int,
              requiredDuringInsert: false,
              defaultValue: const Constant(0))
          .withConverter<Money>($ShiftsTable.$convertertotalExpenses);
  @override
  late final GeneratedColumnWithTypeConverter<Money, int> expectedCash =
      GeneratedColumn<int>('expected_cash', aliasedName, false,
              type: DriftSqlType.int,
              requiredDuringInsert: false,
              defaultValue: const Constant(0))
          .withConverter<Money>($ShiftsTable.$converterexpectedCash);
  @override
  late final GeneratedColumnWithTypeConverter<Money?, int> actualCash =
      GeneratedColumn<int>('actual_cash', aliasedName, true,
              type: DriftSqlType.int, requiredDuringInsert: false)
          .withConverter<Money?>($ShiftsTable.$converteractualCashn);
  static const VerificationMeta _syncedAtMeta =
      const VerificationMeta('syncedAt');
  @override
  late final GeneratedColumn<String> syncedAt = GeneratedColumn<String>(
      'synced_at', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _revMeta = const VerificationMeta('rev');
  @override
  late final GeneratedColumn<int> rev = GeneratedColumn<int>(
      'rev', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(1));
  @override
  List<GeneratedColumn> get $columns => [
        id,
        shiftNumber,
        cashierName,
        startTime,
        endTime,
        openingBalance,
        closingBalance,
        totalSales,
        status,
        date,
        totalReturns,
        totalExpenses,
        expectedCash,
        actualCash,
        syncedAt,
        rev
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'shifts';
  @override
  VerificationContext validateIntegrity(Insertable<ShiftRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('shift_number')) {
      context.handle(
          _shiftNumberMeta,
          shiftNumber.isAcceptableOrUnknown(
              data['shift_number']!, _shiftNumberMeta));
    } else if (isInserting) {
      context.missing(_shiftNumberMeta);
    }
    if (data.containsKey('cashier_name')) {
      context.handle(
          _cashierNameMeta,
          cashierName.isAcceptableOrUnknown(
              data['cashier_name']!, _cashierNameMeta));
    }
    if (data.containsKey('start_time')) {
      context.handle(_startTimeMeta,
          startTime.isAcceptableOrUnknown(data['start_time']!, _startTimeMeta));
    }
    if (data.containsKey('end_time')) {
      context.handle(_endTimeMeta,
          endTime.isAcceptableOrUnknown(data['end_time']!, _endTimeMeta));
    }
    if (data.containsKey('status')) {
      context.handle(_statusMeta,
          status.isAcceptableOrUnknown(data['status']!, _statusMeta));
    }
    if (data.containsKey('date')) {
      context.handle(
          _dateMeta, date.isAcceptableOrUnknown(data['date']!, _dateMeta));
    }
    if (data.containsKey('synced_at')) {
      context.handle(_syncedAtMeta,
          syncedAt.isAcceptableOrUnknown(data['synced_at']!, _syncedAtMeta));
    }
    if (data.containsKey('rev')) {
      context.handle(
          _revMeta, rev.isAcceptableOrUnknown(data['rev']!, _revMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ShiftRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ShiftRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      shiftNumber: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}shift_number'])!,
      cashierName: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}cashier_name']),
      startTime: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}start_time']),
      endTime: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}end_time']),
      openingBalance: $ShiftsTable.$converteropeningBalance.fromSql(
          attachedDatabase.typeMapping.read(
              DriftSqlType.int, data['${effectivePrefix}opening_balance'])!),
      closingBalance: $ShiftsTable.$converterclosingBalancen.fromSql(
          attachedDatabase.typeMapping.read(
              DriftSqlType.int, data['${effectivePrefix}closing_balance'])),
      totalSales: $ShiftsTable.$convertertotalSales.fromSql(attachedDatabase
          .typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}total_sales'])!),
      status: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}status'])!,
      date: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}date']),
      totalReturns: $ShiftsTable.$convertertotalReturns.fromSql(attachedDatabase
          .typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}total_returns'])!),
      totalExpenses: $ShiftsTable.$convertertotalExpenses.fromSql(
          attachedDatabase.typeMapping.read(
              DriftSqlType.int, data['${effectivePrefix}total_expenses'])!),
      expectedCash: $ShiftsTable.$converterexpectedCash.fromSql(attachedDatabase
          .typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}expected_cash'])!),
      actualCash: $ShiftsTable.$converteractualCashn.fromSql(attachedDatabase
          .typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}actual_cash'])),
      syncedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}synced_at']),
      rev: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}rev'])!,
    );
  }

  @override
  $ShiftsTable createAlias(String alias) {
    return $ShiftsTable(attachedDatabase, alias);
  }

  static TypeConverter<Money, int> $converteropeningBalance =
      const MoneyConverter();
  static TypeConverter<Money, int> $converterclosingBalance =
      const MoneyConverter();
  static TypeConverter<Money?, int?> $converterclosingBalancen =
      NullAwareTypeConverter.wrap($converterclosingBalance);
  static TypeConverter<Money, int> $convertertotalSales =
      const MoneyConverter();
  static TypeConverter<Money, int> $convertertotalReturns =
      const MoneyConverter();
  static TypeConverter<Money, int> $convertertotalExpenses =
      const MoneyConverter();
  static TypeConverter<Money, int> $converterexpectedCash =
      const MoneyConverter();
  static TypeConverter<Money, int> $converteractualCash =
      const MoneyConverter();
  static TypeConverter<Money?, int?> $converteractualCashn =
      NullAwareTypeConverter.wrap($converteractualCash);
}

class ShiftRow extends DataClass implements Insertable<ShiftRow> {
  final String id;
  final int shiftNumber;
  final String? cashierName;
  final String? startTime;
  final String? endTime;
  final Money openingBalance;
  final Money? closingBalance;
  final Money totalSales;
  final String status;
  final String? date;
  final Money totalReturns;
  final Money totalExpenses;
  final Money expectedCash;
  final Money? actualCash;
  final String? syncedAt;
  final int rev;
  const ShiftRow(
      {required this.id,
      required this.shiftNumber,
      this.cashierName,
      this.startTime,
      this.endTime,
      required this.openingBalance,
      this.closingBalance,
      required this.totalSales,
      required this.status,
      this.date,
      required this.totalReturns,
      required this.totalExpenses,
      required this.expectedCash,
      this.actualCash,
      this.syncedAt,
      required this.rev});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['shift_number'] = Variable<int>(shiftNumber);
    if (!nullToAbsent || cashierName != null) {
      map['cashier_name'] = Variable<String>(cashierName);
    }
    if (!nullToAbsent || startTime != null) {
      map['start_time'] = Variable<String>(startTime);
    }
    if (!nullToAbsent || endTime != null) {
      map['end_time'] = Variable<String>(endTime);
    }
    {
      map['opening_balance'] = Variable<int>(
          $ShiftsTable.$converteropeningBalance.toSql(openingBalance));
    }
    if (!nullToAbsent || closingBalance != null) {
      map['closing_balance'] = Variable<int>(
          $ShiftsTable.$converterclosingBalancen.toSql(closingBalance));
    }
    {
      map['total_sales'] =
          Variable<int>($ShiftsTable.$convertertotalSales.toSql(totalSales));
    }
    map['status'] = Variable<String>(status);
    if (!nullToAbsent || date != null) {
      map['date'] = Variable<String>(date);
    }
    {
      map['total_returns'] = Variable<int>(
          $ShiftsTable.$convertertotalReturns.toSql(totalReturns));
    }
    {
      map['total_expenses'] = Variable<int>(
          $ShiftsTable.$convertertotalExpenses.toSql(totalExpenses));
    }
    {
      map['expected_cash'] = Variable<int>(
          $ShiftsTable.$converterexpectedCash.toSql(expectedCash));
    }
    if (!nullToAbsent || actualCash != null) {
      map['actual_cash'] =
          Variable<int>($ShiftsTable.$converteractualCashn.toSql(actualCash));
    }
    if (!nullToAbsent || syncedAt != null) {
      map['synced_at'] = Variable<String>(syncedAt);
    }
    map['rev'] = Variable<int>(rev);
    return map;
  }

  ShiftsCompanion toCompanion(bool nullToAbsent) {
    return ShiftsCompanion(
      id: Value(id),
      shiftNumber: Value(shiftNumber),
      cashierName: cashierName == null && nullToAbsent
          ? const Value.absent()
          : Value(cashierName),
      startTime: startTime == null && nullToAbsent
          ? const Value.absent()
          : Value(startTime),
      endTime: endTime == null && nullToAbsent
          ? const Value.absent()
          : Value(endTime),
      openingBalance: Value(openingBalance),
      closingBalance: closingBalance == null && nullToAbsent
          ? const Value.absent()
          : Value(closingBalance),
      totalSales: Value(totalSales),
      status: Value(status),
      date: date == null && nullToAbsent ? const Value.absent() : Value(date),
      totalReturns: Value(totalReturns),
      totalExpenses: Value(totalExpenses),
      expectedCash: Value(expectedCash),
      actualCash: actualCash == null && nullToAbsent
          ? const Value.absent()
          : Value(actualCash),
      syncedAt: syncedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(syncedAt),
      rev: Value(rev),
    );
  }

  factory ShiftRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ShiftRow(
      id: serializer.fromJson<String>(json['id']),
      shiftNumber: serializer.fromJson<int>(json['shiftNumber']),
      cashierName: serializer.fromJson<String?>(json['cashierName']),
      startTime: serializer.fromJson<String?>(json['startTime']),
      endTime: serializer.fromJson<String?>(json['endTime']),
      openingBalance: serializer.fromJson<Money>(json['openingBalance']),
      closingBalance: serializer.fromJson<Money?>(json['closingBalance']),
      totalSales: serializer.fromJson<Money>(json['totalSales']),
      status: serializer.fromJson<String>(json['status']),
      date: serializer.fromJson<String?>(json['date']),
      totalReturns: serializer.fromJson<Money>(json['totalReturns']),
      totalExpenses: serializer.fromJson<Money>(json['totalExpenses']),
      expectedCash: serializer.fromJson<Money>(json['expectedCash']),
      actualCash: serializer.fromJson<Money?>(json['actualCash']),
      syncedAt: serializer.fromJson<String?>(json['syncedAt']),
      rev: serializer.fromJson<int>(json['rev']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'shiftNumber': serializer.toJson<int>(shiftNumber),
      'cashierName': serializer.toJson<String?>(cashierName),
      'startTime': serializer.toJson<String?>(startTime),
      'endTime': serializer.toJson<String?>(endTime),
      'openingBalance': serializer.toJson<Money>(openingBalance),
      'closingBalance': serializer.toJson<Money?>(closingBalance),
      'totalSales': serializer.toJson<Money>(totalSales),
      'status': serializer.toJson<String>(status),
      'date': serializer.toJson<String?>(date),
      'totalReturns': serializer.toJson<Money>(totalReturns),
      'totalExpenses': serializer.toJson<Money>(totalExpenses),
      'expectedCash': serializer.toJson<Money>(expectedCash),
      'actualCash': serializer.toJson<Money?>(actualCash),
      'syncedAt': serializer.toJson<String?>(syncedAt),
      'rev': serializer.toJson<int>(rev),
    };
  }

  ShiftRow copyWith(
          {String? id,
          int? shiftNumber,
          Value<String?> cashierName = const Value.absent(),
          Value<String?> startTime = const Value.absent(),
          Value<String?> endTime = const Value.absent(),
          Money? openingBalance,
          Value<Money?> closingBalance = const Value.absent(),
          Money? totalSales,
          String? status,
          Value<String?> date = const Value.absent(),
          Money? totalReturns,
          Money? totalExpenses,
          Money? expectedCash,
          Value<Money?> actualCash = const Value.absent(),
          Value<String?> syncedAt = const Value.absent(),
          int? rev}) =>
      ShiftRow(
        id: id ?? this.id,
        shiftNumber: shiftNumber ?? this.shiftNumber,
        cashierName: cashierName.present ? cashierName.value : this.cashierName,
        startTime: startTime.present ? startTime.value : this.startTime,
        endTime: endTime.present ? endTime.value : this.endTime,
        openingBalance: openingBalance ?? this.openingBalance,
        closingBalance:
            closingBalance.present ? closingBalance.value : this.closingBalance,
        totalSales: totalSales ?? this.totalSales,
        status: status ?? this.status,
        date: date.present ? date.value : this.date,
        totalReturns: totalReturns ?? this.totalReturns,
        totalExpenses: totalExpenses ?? this.totalExpenses,
        expectedCash: expectedCash ?? this.expectedCash,
        actualCash: actualCash.present ? actualCash.value : this.actualCash,
        syncedAt: syncedAt.present ? syncedAt.value : this.syncedAt,
        rev: rev ?? this.rev,
      );
  ShiftRow copyWithCompanion(ShiftsCompanion data) {
    return ShiftRow(
      id: data.id.present ? data.id.value : this.id,
      shiftNumber:
          data.shiftNumber.present ? data.shiftNumber.value : this.shiftNumber,
      cashierName:
          data.cashierName.present ? data.cashierName.value : this.cashierName,
      startTime: data.startTime.present ? data.startTime.value : this.startTime,
      endTime: data.endTime.present ? data.endTime.value : this.endTime,
      openingBalance: data.openingBalance.present
          ? data.openingBalance.value
          : this.openingBalance,
      closingBalance: data.closingBalance.present
          ? data.closingBalance.value
          : this.closingBalance,
      totalSales:
          data.totalSales.present ? data.totalSales.value : this.totalSales,
      status: data.status.present ? data.status.value : this.status,
      date: data.date.present ? data.date.value : this.date,
      totalReturns: data.totalReturns.present
          ? data.totalReturns.value
          : this.totalReturns,
      totalExpenses: data.totalExpenses.present
          ? data.totalExpenses.value
          : this.totalExpenses,
      expectedCash: data.expectedCash.present
          ? data.expectedCash.value
          : this.expectedCash,
      actualCash:
          data.actualCash.present ? data.actualCash.value : this.actualCash,
      syncedAt: data.syncedAt.present ? data.syncedAt.value : this.syncedAt,
      rev: data.rev.present ? data.rev.value : this.rev,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ShiftRow(')
          ..write('id: $id, ')
          ..write('shiftNumber: $shiftNumber, ')
          ..write('cashierName: $cashierName, ')
          ..write('startTime: $startTime, ')
          ..write('endTime: $endTime, ')
          ..write('openingBalance: $openingBalance, ')
          ..write('closingBalance: $closingBalance, ')
          ..write('totalSales: $totalSales, ')
          ..write('status: $status, ')
          ..write('date: $date, ')
          ..write('totalReturns: $totalReturns, ')
          ..write('totalExpenses: $totalExpenses, ')
          ..write('expectedCash: $expectedCash, ')
          ..write('actualCash: $actualCash, ')
          ..write('syncedAt: $syncedAt, ')
          ..write('rev: $rev')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id,
      shiftNumber,
      cashierName,
      startTime,
      endTime,
      openingBalance,
      closingBalance,
      totalSales,
      status,
      date,
      totalReturns,
      totalExpenses,
      expectedCash,
      actualCash,
      syncedAt,
      rev);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ShiftRow &&
          other.id == this.id &&
          other.shiftNumber == this.shiftNumber &&
          other.cashierName == this.cashierName &&
          other.startTime == this.startTime &&
          other.endTime == this.endTime &&
          other.openingBalance == this.openingBalance &&
          other.closingBalance == this.closingBalance &&
          other.totalSales == this.totalSales &&
          other.status == this.status &&
          other.date == this.date &&
          other.totalReturns == this.totalReturns &&
          other.totalExpenses == this.totalExpenses &&
          other.expectedCash == this.expectedCash &&
          other.actualCash == this.actualCash &&
          other.syncedAt == this.syncedAt &&
          other.rev == this.rev);
}

class ShiftsCompanion extends UpdateCompanion<ShiftRow> {
  final Value<String> id;
  final Value<int> shiftNumber;
  final Value<String?> cashierName;
  final Value<String?> startTime;
  final Value<String?> endTime;
  final Value<Money> openingBalance;
  final Value<Money?> closingBalance;
  final Value<Money> totalSales;
  final Value<String> status;
  final Value<String?> date;
  final Value<Money> totalReturns;
  final Value<Money> totalExpenses;
  final Value<Money> expectedCash;
  final Value<Money?> actualCash;
  final Value<String?> syncedAt;
  final Value<int> rev;
  final Value<int> rowid;
  const ShiftsCompanion({
    this.id = const Value.absent(),
    this.shiftNumber = const Value.absent(),
    this.cashierName = const Value.absent(),
    this.startTime = const Value.absent(),
    this.endTime = const Value.absent(),
    this.openingBalance = const Value.absent(),
    this.closingBalance = const Value.absent(),
    this.totalSales = const Value.absent(),
    this.status = const Value.absent(),
    this.date = const Value.absent(),
    this.totalReturns = const Value.absent(),
    this.totalExpenses = const Value.absent(),
    this.expectedCash = const Value.absent(),
    this.actualCash = const Value.absent(),
    this.syncedAt = const Value.absent(),
    this.rev = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ShiftsCompanion.insert({
    required String id,
    required int shiftNumber,
    this.cashierName = const Value.absent(),
    this.startTime = const Value.absent(),
    this.endTime = const Value.absent(),
    this.openingBalance = const Value.absent(),
    this.closingBalance = const Value.absent(),
    this.totalSales = const Value.absent(),
    this.status = const Value.absent(),
    this.date = const Value.absent(),
    this.totalReturns = const Value.absent(),
    this.totalExpenses = const Value.absent(),
    this.expectedCash = const Value.absent(),
    this.actualCash = const Value.absent(),
    this.syncedAt = const Value.absent(),
    this.rev = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        shiftNumber = Value(shiftNumber);
  static Insertable<ShiftRow> custom({
    Expression<String>? id,
    Expression<int>? shiftNumber,
    Expression<String>? cashierName,
    Expression<String>? startTime,
    Expression<String>? endTime,
    Expression<int>? openingBalance,
    Expression<int>? closingBalance,
    Expression<int>? totalSales,
    Expression<String>? status,
    Expression<String>? date,
    Expression<int>? totalReturns,
    Expression<int>? totalExpenses,
    Expression<int>? expectedCash,
    Expression<int>? actualCash,
    Expression<String>? syncedAt,
    Expression<int>? rev,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (shiftNumber != null) 'shift_number': shiftNumber,
      if (cashierName != null) 'cashier_name': cashierName,
      if (startTime != null) 'start_time': startTime,
      if (endTime != null) 'end_time': endTime,
      if (openingBalance != null) 'opening_balance': openingBalance,
      if (closingBalance != null) 'closing_balance': closingBalance,
      if (totalSales != null) 'total_sales': totalSales,
      if (status != null) 'status': status,
      if (date != null) 'date': date,
      if (totalReturns != null) 'total_returns': totalReturns,
      if (totalExpenses != null) 'total_expenses': totalExpenses,
      if (expectedCash != null) 'expected_cash': expectedCash,
      if (actualCash != null) 'actual_cash': actualCash,
      if (syncedAt != null) 'synced_at': syncedAt,
      if (rev != null) 'rev': rev,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ShiftsCompanion copyWith(
      {Value<String>? id,
      Value<int>? shiftNumber,
      Value<String?>? cashierName,
      Value<String?>? startTime,
      Value<String?>? endTime,
      Value<Money>? openingBalance,
      Value<Money?>? closingBalance,
      Value<Money>? totalSales,
      Value<String>? status,
      Value<String?>? date,
      Value<Money>? totalReturns,
      Value<Money>? totalExpenses,
      Value<Money>? expectedCash,
      Value<Money?>? actualCash,
      Value<String?>? syncedAt,
      Value<int>? rev,
      Value<int>? rowid}) {
    return ShiftsCompanion(
      id: id ?? this.id,
      shiftNumber: shiftNumber ?? this.shiftNumber,
      cashierName: cashierName ?? this.cashierName,
      startTime: startTime ?? this.startTime,
      endTime: endTime ?? this.endTime,
      openingBalance: openingBalance ?? this.openingBalance,
      closingBalance: closingBalance ?? this.closingBalance,
      totalSales: totalSales ?? this.totalSales,
      status: status ?? this.status,
      date: date ?? this.date,
      totalReturns: totalReturns ?? this.totalReturns,
      totalExpenses: totalExpenses ?? this.totalExpenses,
      expectedCash: expectedCash ?? this.expectedCash,
      actualCash: actualCash ?? this.actualCash,
      syncedAt: syncedAt ?? this.syncedAt,
      rev: rev ?? this.rev,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (shiftNumber.present) {
      map['shift_number'] = Variable<int>(shiftNumber.value);
    }
    if (cashierName.present) {
      map['cashier_name'] = Variable<String>(cashierName.value);
    }
    if (startTime.present) {
      map['start_time'] = Variable<String>(startTime.value);
    }
    if (endTime.present) {
      map['end_time'] = Variable<String>(endTime.value);
    }
    if (openingBalance.present) {
      map['opening_balance'] = Variable<int>(
          $ShiftsTable.$converteropeningBalance.toSql(openingBalance.value));
    }
    if (closingBalance.present) {
      map['closing_balance'] = Variable<int>(
          $ShiftsTable.$converterclosingBalancen.toSql(closingBalance.value));
    }
    if (totalSales.present) {
      map['total_sales'] = Variable<int>(
          $ShiftsTable.$convertertotalSales.toSql(totalSales.value));
    }
    if (status.present) {
      map['status'] = Variable<String>(status.value);
    }
    if (date.present) {
      map['date'] = Variable<String>(date.value);
    }
    if (totalReturns.present) {
      map['total_returns'] = Variable<int>(
          $ShiftsTable.$convertertotalReturns.toSql(totalReturns.value));
    }
    if (totalExpenses.present) {
      map['total_expenses'] = Variable<int>(
          $ShiftsTable.$convertertotalExpenses.toSql(totalExpenses.value));
    }
    if (expectedCash.present) {
      map['expected_cash'] = Variable<int>(
          $ShiftsTable.$converterexpectedCash.toSql(expectedCash.value));
    }
    if (actualCash.present) {
      map['actual_cash'] = Variable<int>(
          $ShiftsTable.$converteractualCashn.toSql(actualCash.value));
    }
    if (syncedAt.present) {
      map['synced_at'] = Variable<String>(syncedAt.value);
    }
    if (rev.present) {
      map['rev'] = Variable<int>(rev.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ShiftsCompanion(')
          ..write('id: $id, ')
          ..write('shiftNumber: $shiftNumber, ')
          ..write('cashierName: $cashierName, ')
          ..write('startTime: $startTime, ')
          ..write('endTime: $endTime, ')
          ..write('openingBalance: $openingBalance, ')
          ..write('closingBalance: $closingBalance, ')
          ..write('totalSales: $totalSales, ')
          ..write('status: $status, ')
          ..write('date: $date, ')
          ..write('totalReturns: $totalReturns, ')
          ..write('totalExpenses: $totalExpenses, ')
          ..write('expectedCash: $expectedCash, ')
          ..write('actualCash: $actualCash, ')
          ..write('syncedAt: $syncedAt, ')
          ..write('rev: $rev, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $StockMovementsTable extends StockMovements
    with TableInfo<$StockMovementsTable, StockMovement> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $StockMovementsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _itemIdMeta = const VerificationMeta('itemId');
  @override
  late final GeneratedColumn<int> itemId = GeneratedColumn<int>(
      'item_id', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: true);
  static const VerificationMeta _refTypeMeta =
      const VerificationMeta('refType');
  @override
  late final GeneratedColumn<String> refType = GeneratedColumn<String>(
      'ref_type', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _refIdMeta = const VerificationMeta('refId');
  @override
  late final GeneratedColumn<String> refId = GeneratedColumn<String>(
      'ref_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _packsDeltaMeta =
      const VerificationMeta('packsDelta');
  @override
  late final GeneratedColumn<int> packsDelta = GeneratedColumn<int>(
      'packs_delta', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _unitsDeltaMeta =
      const VerificationMeta('unitsDelta');
  @override
  late final GeneratedColumn<int> unitsDelta = GeneratedColumn<int>(
      'units_delta', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _atMeta = const VerificationMeta('at');
  @override
  late final GeneratedColumn<String> at = GeneratedColumn<String>(
      'at', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _reasonMeta = const VerificationMeta('reason');
  @override
  late final GeneratedColumn<String> reason = GeneratedColumn<String>(
      'reason', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  @override
  List<GeneratedColumn> get $columns =>
      [id, itemId, refType, refId, packsDelta, unitsDelta, at, reason];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'stock_movements';
  @override
  VerificationContext validateIntegrity(Insertable<StockMovement> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('item_id')) {
      context.handle(_itemIdMeta,
          itemId.isAcceptableOrUnknown(data['item_id']!, _itemIdMeta));
    } else if (isInserting) {
      context.missing(_itemIdMeta);
    }
    if (data.containsKey('ref_type')) {
      context.handle(_refTypeMeta,
          refType.isAcceptableOrUnknown(data['ref_type']!, _refTypeMeta));
    } else if (isInserting) {
      context.missing(_refTypeMeta);
    }
    if (data.containsKey('ref_id')) {
      context.handle(
          _refIdMeta, refId.isAcceptableOrUnknown(data['ref_id']!, _refIdMeta));
    } else if (isInserting) {
      context.missing(_refIdMeta);
    }
    if (data.containsKey('packs_delta')) {
      context.handle(
          _packsDeltaMeta,
          packsDelta.isAcceptableOrUnknown(
              data['packs_delta']!, _packsDeltaMeta));
    }
    if (data.containsKey('units_delta')) {
      context.handle(
          _unitsDeltaMeta,
          unitsDelta.isAcceptableOrUnknown(
              data['units_delta']!, _unitsDeltaMeta));
    }
    if (data.containsKey('at')) {
      context.handle(_atMeta, at.isAcceptableOrUnknown(data['at']!, _atMeta));
    } else if (isInserting) {
      context.missing(_atMeta);
    }
    if (data.containsKey('reason')) {
      context.handle(_reasonMeta,
          reason.isAcceptableOrUnknown(data['reason']!, _reasonMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
        {refType, refId, itemId},
      ];
  @override
  StockMovement map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return StockMovement(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      itemId: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}item_id'])!,
      refType: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}ref_type'])!,
      refId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}ref_id'])!,
      packsDelta: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}packs_delta'])!,
      unitsDelta: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}units_delta'])!,
      at: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}at'])!,
      reason: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}reason'])!,
    );
  }

  @override
  $StockMovementsTable createAlias(String alias) {
    return $StockMovementsTable(attachedDatabase, alias);
  }
}

class StockMovement extends DataClass implements Insertable<StockMovement> {
  final String id;
  final int itemId;
  final String refType;
  final String refId;
  final int packsDelta;
  final int unitsDelta;
  final String at;
  final String reason;
  const StockMovement(
      {required this.id,
      required this.itemId,
      required this.refType,
      required this.refId,
      required this.packsDelta,
      required this.unitsDelta,
      required this.at,
      required this.reason});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['item_id'] = Variable<int>(itemId);
    map['ref_type'] = Variable<String>(refType);
    map['ref_id'] = Variable<String>(refId);
    map['packs_delta'] = Variable<int>(packsDelta);
    map['units_delta'] = Variable<int>(unitsDelta);
    map['at'] = Variable<String>(at);
    map['reason'] = Variable<String>(reason);
    return map;
  }

  StockMovementsCompanion toCompanion(bool nullToAbsent) {
    return StockMovementsCompanion(
      id: Value(id),
      itemId: Value(itemId),
      refType: Value(refType),
      refId: Value(refId),
      packsDelta: Value(packsDelta),
      unitsDelta: Value(unitsDelta),
      at: Value(at),
      reason: Value(reason),
    );
  }

  factory StockMovement.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return StockMovement(
      id: serializer.fromJson<String>(json['id']),
      itemId: serializer.fromJson<int>(json['itemId']),
      refType: serializer.fromJson<String>(json['refType']),
      refId: serializer.fromJson<String>(json['refId']),
      packsDelta: serializer.fromJson<int>(json['packsDelta']),
      unitsDelta: serializer.fromJson<int>(json['unitsDelta']),
      at: serializer.fromJson<String>(json['at']),
      reason: serializer.fromJson<String>(json['reason']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'itemId': serializer.toJson<int>(itemId),
      'refType': serializer.toJson<String>(refType),
      'refId': serializer.toJson<String>(refId),
      'packsDelta': serializer.toJson<int>(packsDelta),
      'unitsDelta': serializer.toJson<int>(unitsDelta),
      'at': serializer.toJson<String>(at),
      'reason': serializer.toJson<String>(reason),
    };
  }

  StockMovement copyWith(
          {String? id,
          int? itemId,
          String? refType,
          String? refId,
          int? packsDelta,
          int? unitsDelta,
          String? at,
          String? reason}) =>
      StockMovement(
        id: id ?? this.id,
        itemId: itemId ?? this.itemId,
        refType: refType ?? this.refType,
        refId: refId ?? this.refId,
        packsDelta: packsDelta ?? this.packsDelta,
        unitsDelta: unitsDelta ?? this.unitsDelta,
        at: at ?? this.at,
        reason: reason ?? this.reason,
      );
  StockMovement copyWithCompanion(StockMovementsCompanion data) {
    return StockMovement(
      id: data.id.present ? data.id.value : this.id,
      itemId: data.itemId.present ? data.itemId.value : this.itemId,
      refType: data.refType.present ? data.refType.value : this.refType,
      refId: data.refId.present ? data.refId.value : this.refId,
      packsDelta:
          data.packsDelta.present ? data.packsDelta.value : this.packsDelta,
      unitsDelta:
          data.unitsDelta.present ? data.unitsDelta.value : this.unitsDelta,
      at: data.at.present ? data.at.value : this.at,
      reason: data.reason.present ? data.reason.value : this.reason,
    );
  }

  @override
  String toString() {
    return (StringBuffer('StockMovement(')
          ..write('id: $id, ')
          ..write('itemId: $itemId, ')
          ..write('refType: $refType, ')
          ..write('refId: $refId, ')
          ..write('packsDelta: $packsDelta, ')
          ..write('unitsDelta: $unitsDelta, ')
          ..write('at: $at, ')
          ..write('reason: $reason')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(
      id, itemId, refType, refId, packsDelta, unitsDelta, at, reason);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is StockMovement &&
          other.id == this.id &&
          other.itemId == this.itemId &&
          other.refType == this.refType &&
          other.refId == this.refId &&
          other.packsDelta == this.packsDelta &&
          other.unitsDelta == this.unitsDelta &&
          other.at == this.at &&
          other.reason == this.reason);
}

class StockMovementsCompanion extends UpdateCompanion<StockMovement> {
  final Value<String> id;
  final Value<int> itemId;
  final Value<String> refType;
  final Value<String> refId;
  final Value<int> packsDelta;
  final Value<int> unitsDelta;
  final Value<String> at;
  final Value<String> reason;
  final Value<int> rowid;
  const StockMovementsCompanion({
    this.id = const Value.absent(),
    this.itemId = const Value.absent(),
    this.refType = const Value.absent(),
    this.refId = const Value.absent(),
    this.packsDelta = const Value.absent(),
    this.unitsDelta = const Value.absent(),
    this.at = const Value.absent(),
    this.reason = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  StockMovementsCompanion.insert({
    required String id,
    required int itemId,
    required String refType,
    required String refId,
    this.packsDelta = const Value.absent(),
    this.unitsDelta = const Value.absent(),
    required String at,
    this.reason = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        itemId = Value(itemId),
        refType = Value(refType),
        refId = Value(refId),
        at = Value(at);
  static Insertable<StockMovement> custom({
    Expression<String>? id,
    Expression<int>? itemId,
    Expression<String>? refType,
    Expression<String>? refId,
    Expression<int>? packsDelta,
    Expression<int>? unitsDelta,
    Expression<String>? at,
    Expression<String>? reason,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (itemId != null) 'item_id': itemId,
      if (refType != null) 'ref_type': refType,
      if (refId != null) 'ref_id': refId,
      if (packsDelta != null) 'packs_delta': packsDelta,
      if (unitsDelta != null) 'units_delta': unitsDelta,
      if (at != null) 'at': at,
      if (reason != null) 'reason': reason,
      if (rowid != null) 'rowid': rowid,
    });
  }

  StockMovementsCompanion copyWith(
      {Value<String>? id,
      Value<int>? itemId,
      Value<String>? refType,
      Value<String>? refId,
      Value<int>? packsDelta,
      Value<int>? unitsDelta,
      Value<String>? at,
      Value<String>? reason,
      Value<int>? rowid}) {
    return StockMovementsCompanion(
      id: id ?? this.id,
      itemId: itemId ?? this.itemId,
      refType: refType ?? this.refType,
      refId: refId ?? this.refId,
      packsDelta: packsDelta ?? this.packsDelta,
      unitsDelta: unitsDelta ?? this.unitsDelta,
      at: at ?? this.at,
      reason: reason ?? this.reason,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (itemId.present) {
      map['item_id'] = Variable<int>(itemId.value);
    }
    if (refType.present) {
      map['ref_type'] = Variable<String>(refType.value);
    }
    if (refId.present) {
      map['ref_id'] = Variable<String>(refId.value);
    }
    if (packsDelta.present) {
      map['packs_delta'] = Variable<int>(packsDelta.value);
    }
    if (unitsDelta.present) {
      map['units_delta'] = Variable<int>(unitsDelta.value);
    }
    if (at.present) {
      map['at'] = Variable<String>(at.value);
    }
    if (reason.present) {
      map['reason'] = Variable<String>(reason.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('StockMovementsCompanion(')
          ..write('id: $id, ')
          ..write('itemId: $itemId, ')
          ..write('refType: $refType, ')
          ..write('refId: $refId, ')
          ..write('packsDelta: $packsDelta, ')
          ..write('unitsDelta: $unitsDelta, ')
          ..write('at: $at, ')
          ..write('reason: $reason, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $ExpensesTable extends Expenses
    with TableInfo<$ExpensesTable, StockMovementRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ExpensesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _dateMeta = const VerificationMeta('date');
  @override
  late final GeneratedColumn<String> date = GeneratedColumn<String>(
      'date', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _timeMeta = const VerificationMeta('time');
  @override
  late final GeneratedColumn<String> time = GeneratedColumn<String>(
      'time', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _kindMeta = const VerificationMeta('kind');
  @override
  late final GeneratedColumn<String> kind = GeneratedColumn<String>(
      'kind', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('general'));
  @override
  late final GeneratedColumnWithTypeConverter<Money, int> amount =
      GeneratedColumn<int>('amount', aliasedName, false,
              type: DriftSqlType.int, requiredDuringInsert: true)
          .withConverter<Money>($ExpensesTable.$converteramount);
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
      'note', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<String> createdAt = GeneratedColumn<String>(
      'created_at', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _syncedAtMeta =
      const VerificationMeta('syncedAt');
  @override
  late final GeneratedColumn<String> syncedAt = GeneratedColumn<String>(
      'synced_at', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _revMeta = const VerificationMeta('rev');
  @override
  late final GeneratedColumn<int> rev = GeneratedColumn<int>(
      'rev', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(1));
  @override
  List<GeneratedColumn> get $columns =>
      [id, date, time, kind, amount, note, createdAt, syncedAt, rev];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'expenses';
  @override
  VerificationContext validateIntegrity(Insertable<StockMovementRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('date')) {
      context.handle(
          _dateMeta, date.isAcceptableOrUnknown(data['date']!, _dateMeta));
    }
    if (data.containsKey('time')) {
      context.handle(
          _timeMeta, time.isAcceptableOrUnknown(data['time']!, _timeMeta));
    }
    if (data.containsKey('kind')) {
      context.handle(
          _kindMeta, kind.isAcceptableOrUnknown(data['kind']!, _kindMeta));
    }
    if (data.containsKey('note')) {
      context.handle(
          _noteMeta, note.isAcceptableOrUnknown(data['note']!, _noteMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    }
    if (data.containsKey('synced_at')) {
      context.handle(_syncedAtMeta,
          syncedAt.isAcceptableOrUnknown(data['synced_at']!, _syncedAtMeta));
    }
    if (data.containsKey('rev')) {
      context.handle(
          _revMeta, rev.isAcceptableOrUnknown(data['rev']!, _revMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  StockMovementRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return StockMovementRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      date: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}date']),
      time: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}time']),
      kind: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}kind'])!,
      amount: $ExpensesTable.$converteramount.fromSql(attachedDatabase
          .typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}amount'])!),
      note: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}note']),
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}created_at']),
      syncedAt: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}synced_at']),
      rev: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}rev'])!,
    );
  }

  @override
  $ExpensesTable createAlias(String alias) {
    return $ExpensesTable(attachedDatabase, alias);
  }

  static TypeConverter<Money, int> $converteramount = const MoneyConverter();
}

class StockMovementRow extends DataClass
    implements Insertable<StockMovementRow> {
  final String id;
  final String? date;
  final String? time;
  final String kind;
  final Money amount;
  final String? note;
  final String? createdAt;
  final String? syncedAt;
  final int rev;
  const StockMovementRow(
      {required this.id,
      this.date,
      this.time,
      required this.kind,
      required this.amount,
      this.note,
      this.createdAt,
      this.syncedAt,
      required this.rev});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    if (!nullToAbsent || date != null) {
      map['date'] = Variable<String>(date);
    }
    if (!nullToAbsent || time != null) {
      map['time'] = Variable<String>(time);
    }
    map['kind'] = Variable<String>(kind);
    {
      map['amount'] =
          Variable<int>($ExpensesTable.$converteramount.toSql(amount));
    }
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    if (!nullToAbsent || createdAt != null) {
      map['created_at'] = Variable<String>(createdAt);
    }
    if (!nullToAbsent || syncedAt != null) {
      map['synced_at'] = Variable<String>(syncedAt);
    }
    map['rev'] = Variable<int>(rev);
    return map;
  }

  ExpensesCompanion toCompanion(bool nullToAbsent) {
    return ExpensesCompanion(
      id: Value(id),
      date: date == null && nullToAbsent ? const Value.absent() : Value(date),
      time: time == null && nullToAbsent ? const Value.absent() : Value(time),
      kind: Value(kind),
      amount: Value(amount),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      createdAt: createdAt == null && nullToAbsent
          ? const Value.absent()
          : Value(createdAt),
      syncedAt: syncedAt == null && nullToAbsent
          ? const Value.absent()
          : Value(syncedAt),
      rev: Value(rev),
    );
  }

  factory StockMovementRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return StockMovementRow(
      id: serializer.fromJson<String>(json['id']),
      date: serializer.fromJson<String?>(json['date']),
      time: serializer.fromJson<String?>(json['time']),
      kind: serializer.fromJson<String>(json['kind']),
      amount: serializer.fromJson<Money>(json['amount']),
      note: serializer.fromJson<String?>(json['note']),
      createdAt: serializer.fromJson<String?>(json['createdAt']),
      syncedAt: serializer.fromJson<String?>(json['syncedAt']),
      rev: serializer.fromJson<int>(json['rev']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'date': serializer.toJson<String?>(date),
      'time': serializer.toJson<String?>(time),
      'kind': serializer.toJson<String>(kind),
      'amount': serializer.toJson<Money>(amount),
      'note': serializer.toJson<String?>(note),
      'createdAt': serializer.toJson<String?>(createdAt),
      'syncedAt': serializer.toJson<String?>(syncedAt),
      'rev': serializer.toJson<int>(rev),
    };
  }

  StockMovementRow copyWith(
          {String? id,
          Value<String?> date = const Value.absent(),
          Value<String?> time = const Value.absent(),
          String? kind,
          Money? amount,
          Value<String?> note = const Value.absent(),
          Value<String?> createdAt = const Value.absent(),
          Value<String?> syncedAt = const Value.absent(),
          int? rev}) =>
      StockMovementRow(
        id: id ?? this.id,
        date: date.present ? date.value : this.date,
        time: time.present ? time.value : this.time,
        kind: kind ?? this.kind,
        amount: amount ?? this.amount,
        note: note.present ? note.value : this.note,
        createdAt: createdAt.present ? createdAt.value : this.createdAt,
        syncedAt: syncedAt.present ? syncedAt.value : this.syncedAt,
        rev: rev ?? this.rev,
      );
  StockMovementRow copyWithCompanion(ExpensesCompanion data) {
    return StockMovementRow(
      id: data.id.present ? data.id.value : this.id,
      date: data.date.present ? data.date.value : this.date,
      time: data.time.present ? data.time.value : this.time,
      kind: data.kind.present ? data.kind.value : this.kind,
      amount: data.amount.present ? data.amount.value : this.amount,
      note: data.note.present ? data.note.value : this.note,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      syncedAt: data.syncedAt.present ? data.syncedAt.value : this.syncedAt,
      rev: data.rev.present ? data.rev.value : this.rev,
    );
  }

  @override
  String toString() {
    return (StringBuffer('StockMovementRow(')
          ..write('id: $id, ')
          ..write('date: $date, ')
          ..write('time: $time, ')
          ..write('kind: $kind, ')
          ..write('amount: $amount, ')
          ..write('note: $note, ')
          ..write('createdAt: $createdAt, ')
          ..write('syncedAt: $syncedAt, ')
          ..write('rev: $rev')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, date, time, kind, amount, note, createdAt, syncedAt, rev);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is StockMovementRow &&
          other.id == this.id &&
          other.date == this.date &&
          other.time == this.time &&
          other.kind == this.kind &&
          other.amount == this.amount &&
          other.note == this.note &&
          other.createdAt == this.createdAt &&
          other.syncedAt == this.syncedAt &&
          other.rev == this.rev);
}

class ExpensesCompanion extends UpdateCompanion<StockMovementRow> {
  final Value<String> id;
  final Value<String?> date;
  final Value<String?> time;
  final Value<String> kind;
  final Value<Money> amount;
  final Value<String?> note;
  final Value<String?> createdAt;
  final Value<String?> syncedAt;
  final Value<int> rev;
  final Value<int> rowid;
  const ExpensesCompanion({
    this.id = const Value.absent(),
    this.date = const Value.absent(),
    this.time = const Value.absent(),
    this.kind = const Value.absent(),
    this.amount = const Value.absent(),
    this.note = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.syncedAt = const Value.absent(),
    this.rev = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ExpensesCompanion.insert({
    required String id,
    this.date = const Value.absent(),
    this.time = const Value.absent(),
    this.kind = const Value.absent(),
    required Money amount,
    this.note = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.syncedAt = const Value.absent(),
    this.rev = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        amount = Value(amount);
  static Insertable<StockMovementRow> custom({
    Expression<String>? id,
    Expression<String>? date,
    Expression<String>? time,
    Expression<String>? kind,
    Expression<int>? amount,
    Expression<String>? note,
    Expression<String>? createdAt,
    Expression<String>? syncedAt,
    Expression<int>? rev,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (date != null) 'date': date,
      if (time != null) 'time': time,
      if (kind != null) 'kind': kind,
      if (amount != null) 'amount': amount,
      if (note != null) 'note': note,
      if (createdAt != null) 'created_at': createdAt,
      if (syncedAt != null) 'synced_at': syncedAt,
      if (rev != null) 'rev': rev,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ExpensesCompanion copyWith(
      {Value<String>? id,
      Value<String?>? date,
      Value<String?>? time,
      Value<String>? kind,
      Value<Money>? amount,
      Value<String?>? note,
      Value<String?>? createdAt,
      Value<String?>? syncedAt,
      Value<int>? rev,
      Value<int>? rowid}) {
    return ExpensesCompanion(
      id: id ?? this.id,
      date: date ?? this.date,
      time: time ?? this.time,
      kind: kind ?? this.kind,
      amount: amount ?? this.amount,
      note: note ?? this.note,
      createdAt: createdAt ?? this.createdAt,
      syncedAt: syncedAt ?? this.syncedAt,
      rev: rev ?? this.rev,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (date.present) {
      map['date'] = Variable<String>(date.value);
    }
    if (time.present) {
      map['time'] = Variable<String>(time.value);
    }
    if (kind.present) {
      map['kind'] = Variable<String>(kind.value);
    }
    if (amount.present) {
      map['amount'] =
          Variable<int>($ExpensesTable.$converteramount.toSql(amount.value));
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<String>(createdAt.value);
    }
    if (syncedAt.present) {
      map['synced_at'] = Variable<String>(syncedAt.value);
    }
    if (rev.present) {
      map['rev'] = Variable<int>(rev.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ExpensesCompanion(')
          ..write('id: $id, ')
          ..write('date: $date, ')
          ..write('time: $time, ')
          ..write('kind: $kind, ')
          ..write('amount: $amount, ')
          ..write('note: $note, ')
          ..write('createdAt: $createdAt, ')
          ..write('syncedAt: $syncedAt, ')
          ..write('rev: $rev, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SyncOutboxTable extends SyncOutbox
    with TableInfo<$SyncOutboxTable, OutboxRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncOutboxTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      hasAutoIncrement: true,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultConstraints:
          GeneratedColumn.constraintIsAlways('PRIMARY KEY AUTOINCREMENT'));
  static const VerificationMeta _entityMeta = const VerificationMeta('entity');
  @override
  late final GeneratedColumn<String> entity = GeneratedColumn<String>(
      'entity', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _entityIdMeta =
      const VerificationMeta('entityId');
  @override
  late final GeneratedColumn<String> entityId = GeneratedColumn<String>(
      'entity_id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _actionMeta = const VerificationMeta('action');
  @override
  late final GeneratedColumn<String> action = GeneratedColumn<String>(
      'action', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _payloadMeta =
      const VerificationMeta('payload');
  @override
  late final GeneratedColumn<String> payload = GeneratedColumn<String>(
      'payload', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<String> createdAt = GeneratedColumn<String>(
      'created_at', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _attemptsMeta =
      const VerificationMeta('attempts');
  @override
  late final GeneratedColumn<int> attempts = GeneratedColumn<int>(
      'attempts', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(0));
  static const VerificationMeta _lastErrorMeta =
      const VerificationMeta('lastError');
  @override
  late final GeneratedColumn<String> lastError = GeneratedColumn<String>(
      'last_error', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _revMeta = const VerificationMeta('rev');
  @override
  late final GeneratedColumn<int> rev = GeneratedColumn<int>(
      'rev', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(1));
  @override
  List<GeneratedColumn> get $columns => [
        id,
        entity,
        entityId,
        action,
        payload,
        createdAt,
        attempts,
        lastError,
        rev
      ];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_outbox';
  @override
  VerificationContext validateIntegrity(Insertable<OutboxRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('entity')) {
      context.handle(_entityMeta,
          entity.isAcceptableOrUnknown(data['entity']!, _entityMeta));
    } else if (isInserting) {
      context.missing(_entityMeta);
    }
    if (data.containsKey('entity_id')) {
      context.handle(_entityIdMeta,
          entityId.isAcceptableOrUnknown(data['entity_id']!, _entityIdMeta));
    } else if (isInserting) {
      context.missing(_entityIdMeta);
    }
    if (data.containsKey('action')) {
      context.handle(_actionMeta,
          action.isAcceptableOrUnknown(data['action']!, _actionMeta));
    } else if (isInserting) {
      context.missing(_actionMeta);
    }
    if (data.containsKey('payload')) {
      context.handle(_payloadMeta,
          payload.isAcceptableOrUnknown(data['payload']!, _payloadMeta));
    } else if (isInserting) {
      context.missing(_payloadMeta);
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    } else if (isInserting) {
      context.missing(_createdAtMeta);
    }
    if (data.containsKey('attempts')) {
      context.handle(_attemptsMeta,
          attempts.isAcceptableOrUnknown(data['attempts']!, _attemptsMeta));
    }
    if (data.containsKey('last_error')) {
      context.handle(_lastErrorMeta,
          lastError.isAcceptableOrUnknown(data['last_error']!, _lastErrorMeta));
    }
    if (data.containsKey('rev')) {
      context.handle(
          _revMeta, rev.isAcceptableOrUnknown(data['rev']!, _revMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  List<Set<GeneratedColumn>> get uniqueKeys => [
        {entity, entityId},
      ];
  @override
  OutboxRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return OutboxRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      entity: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}entity'])!,
      entityId: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}entity_id'])!,
      action: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}action'])!,
      payload: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}payload'])!,
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}created_at'])!,
      attempts: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}attempts'])!,
      lastError: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}last_error']),
      rev: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}rev'])!,
    );
  }

  @override
  $SyncOutboxTable createAlias(String alias) {
    return $SyncOutboxTable(attachedDatabase, alias);
  }
}

class OutboxRow extends DataClass implements Insertable<OutboxRow> {
  final int id;
  final String entity;
  final String entityId;
  final String action;
  final String payload;
  final String createdAt;
  final int attempts;
  final String? lastError;
  final int rev;
  const OutboxRow(
      {required this.id,
      required this.entity,
      required this.entityId,
      required this.action,
      required this.payload,
      required this.createdAt,
      required this.attempts,
      this.lastError,
      required this.rev});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['entity'] = Variable<String>(entity);
    map['entity_id'] = Variable<String>(entityId);
    map['action'] = Variable<String>(action);
    map['payload'] = Variable<String>(payload);
    map['created_at'] = Variable<String>(createdAt);
    map['attempts'] = Variable<int>(attempts);
    if (!nullToAbsent || lastError != null) {
      map['last_error'] = Variable<String>(lastError);
    }
    map['rev'] = Variable<int>(rev);
    return map;
  }

  SyncOutboxCompanion toCompanion(bool nullToAbsent) {
    return SyncOutboxCompanion(
      id: Value(id),
      entity: Value(entity),
      entityId: Value(entityId),
      action: Value(action),
      payload: Value(payload),
      createdAt: Value(createdAt),
      attempts: Value(attempts),
      lastError: lastError == null && nullToAbsent
          ? const Value.absent()
          : Value(lastError),
      rev: Value(rev),
    );
  }

  factory OutboxRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return OutboxRow(
      id: serializer.fromJson<int>(json['id']),
      entity: serializer.fromJson<String>(json['entity']),
      entityId: serializer.fromJson<String>(json['entityId']),
      action: serializer.fromJson<String>(json['action']),
      payload: serializer.fromJson<String>(json['payload']),
      createdAt: serializer.fromJson<String>(json['createdAt']),
      attempts: serializer.fromJson<int>(json['attempts']),
      lastError: serializer.fromJson<String?>(json['lastError']),
      rev: serializer.fromJson<int>(json['rev']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'entity': serializer.toJson<String>(entity),
      'entityId': serializer.toJson<String>(entityId),
      'action': serializer.toJson<String>(action),
      'payload': serializer.toJson<String>(payload),
      'createdAt': serializer.toJson<String>(createdAt),
      'attempts': serializer.toJson<int>(attempts),
      'lastError': serializer.toJson<String?>(lastError),
      'rev': serializer.toJson<int>(rev),
    };
  }

  OutboxRow copyWith(
          {int? id,
          String? entity,
          String? entityId,
          String? action,
          String? payload,
          String? createdAt,
          int? attempts,
          Value<String?> lastError = const Value.absent(),
          int? rev}) =>
      OutboxRow(
        id: id ?? this.id,
        entity: entity ?? this.entity,
        entityId: entityId ?? this.entityId,
        action: action ?? this.action,
        payload: payload ?? this.payload,
        createdAt: createdAt ?? this.createdAt,
        attempts: attempts ?? this.attempts,
        lastError: lastError.present ? lastError.value : this.lastError,
        rev: rev ?? this.rev,
      );
  OutboxRow copyWithCompanion(SyncOutboxCompanion data) {
    return OutboxRow(
      id: data.id.present ? data.id.value : this.id,
      entity: data.entity.present ? data.entity.value : this.entity,
      entityId: data.entityId.present ? data.entityId.value : this.entityId,
      action: data.action.present ? data.action.value : this.action,
      payload: data.payload.present ? data.payload.value : this.payload,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      attempts: data.attempts.present ? data.attempts.value : this.attempts,
      lastError: data.lastError.present ? data.lastError.value : this.lastError,
      rev: data.rev.present ? data.rev.value : this.rev,
    );
  }

  @override
  String toString() {
    return (StringBuffer('OutboxRow(')
          ..write('id: $id, ')
          ..write('entity: $entity, ')
          ..write('entityId: $entityId, ')
          ..write('action: $action, ')
          ..write('payload: $payload, ')
          ..write('createdAt: $createdAt, ')
          ..write('attempts: $attempts, ')
          ..write('lastError: $lastError, ')
          ..write('rev: $rev')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, entity, entityId, action, payload,
      createdAt, attempts, lastError, rev);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is OutboxRow &&
          other.id == this.id &&
          other.entity == this.entity &&
          other.entityId == this.entityId &&
          other.action == this.action &&
          other.payload == this.payload &&
          other.createdAt == this.createdAt &&
          other.attempts == this.attempts &&
          other.lastError == this.lastError &&
          other.rev == this.rev);
}

class SyncOutboxCompanion extends UpdateCompanion<OutboxRow> {
  final Value<int> id;
  final Value<String> entity;
  final Value<String> entityId;
  final Value<String> action;
  final Value<String> payload;
  final Value<String> createdAt;
  final Value<int> attempts;
  final Value<String?> lastError;
  final Value<int> rev;
  const SyncOutboxCompanion({
    this.id = const Value.absent(),
    this.entity = const Value.absent(),
    this.entityId = const Value.absent(),
    this.action = const Value.absent(),
    this.payload = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.attempts = const Value.absent(),
    this.lastError = const Value.absent(),
    this.rev = const Value.absent(),
  });
  SyncOutboxCompanion.insert({
    this.id = const Value.absent(),
    required String entity,
    required String entityId,
    required String action,
    required String payload,
    required String createdAt,
    this.attempts = const Value.absent(),
    this.lastError = const Value.absent(),
    this.rev = const Value.absent(),
  })  : entity = Value(entity),
        entityId = Value(entityId),
        action = Value(action),
        payload = Value(payload),
        createdAt = Value(createdAt);
  static Insertable<OutboxRow> custom({
    Expression<int>? id,
    Expression<String>? entity,
    Expression<String>? entityId,
    Expression<String>? action,
    Expression<String>? payload,
    Expression<String>? createdAt,
    Expression<int>? attempts,
    Expression<String>? lastError,
    Expression<int>? rev,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (entity != null) 'entity': entity,
      if (entityId != null) 'entity_id': entityId,
      if (action != null) 'action': action,
      if (payload != null) 'payload': payload,
      if (createdAt != null) 'created_at': createdAt,
      if (attempts != null) 'attempts': attempts,
      if (lastError != null) 'last_error': lastError,
      if (rev != null) 'rev': rev,
    });
  }

  SyncOutboxCompanion copyWith(
      {Value<int>? id,
      Value<String>? entity,
      Value<String>? entityId,
      Value<String>? action,
      Value<String>? payload,
      Value<String>? createdAt,
      Value<int>? attempts,
      Value<String?>? lastError,
      Value<int>? rev}) {
    return SyncOutboxCompanion(
      id: id ?? this.id,
      entity: entity ?? this.entity,
      entityId: entityId ?? this.entityId,
      action: action ?? this.action,
      payload: payload ?? this.payload,
      createdAt: createdAt ?? this.createdAt,
      attempts: attempts ?? this.attempts,
      lastError: lastError ?? this.lastError,
      rev: rev ?? this.rev,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (entity.present) {
      map['entity'] = Variable<String>(entity.value);
    }
    if (entityId.present) {
      map['entity_id'] = Variable<String>(entityId.value);
    }
    if (action.present) {
      map['action'] = Variable<String>(action.value);
    }
    if (payload.present) {
      map['payload'] = Variable<String>(payload.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<String>(createdAt.value);
    }
    if (attempts.present) {
      map['attempts'] = Variable<int>(attempts.value);
    }
    if (lastError.present) {
      map['last_error'] = Variable<String>(lastError.value);
    }
    if (rev.present) {
      map['rev'] = Variable<int>(rev.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncOutboxCompanion(')
          ..write('id: $id, ')
          ..write('entity: $entity, ')
          ..write('entityId: $entityId, ')
          ..write('action: $action, ')
          ..write('payload: $payload, ')
          ..write('createdAt: $createdAt, ')
          ..write('attempts: $attempts, ')
          ..write('lastError: $lastError, ')
          ..write('rev: $rev')
          ..write(')'))
        .toString();
  }
}

class $SyncMetaTable extends SyncMeta
    with TableInfo<$SyncMetaTable, SyncMetaRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SyncMetaTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
      'key', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
      'value', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns => [key, value];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'sync_meta';
  @override
  VerificationContext validateIntegrity(Insertable<SyncMetaRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(
          _keyMeta, key.isAcceptableOrUnknown(data['key']!, _keyMeta));
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
          _valueMeta, value.isAcceptableOrUnknown(data['value']!, _valueMeta));
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  SyncMetaRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SyncMetaRow(
      key: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}key'])!,
      value: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}value'])!,
    );
  }

  @override
  $SyncMetaTable createAlias(String alias) {
    return $SyncMetaTable(attachedDatabase, alias);
  }
}

class SyncMetaRow extends DataClass implements Insertable<SyncMetaRow> {
  final String key;
  final String value;
  const SyncMetaRow({required this.key, required this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    return map;
  }

  SyncMetaCompanion toCompanion(bool nullToAbsent) {
    return SyncMetaCompanion(
      key: Value(key),
      value: Value(value),
    );
  }

  factory SyncMetaRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SyncMetaRow(
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String>(json['value']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String>(value),
    };
  }

  SyncMetaRow copyWith({String? key, String? value}) => SyncMetaRow(
        key: key ?? this.key,
        value: value ?? this.value,
      );
  SyncMetaRow copyWithCompanion(SyncMetaCompanion data) {
    return SyncMetaRow(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SyncMetaRow(')
          ..write('key: $key, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, value);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SyncMetaRow &&
          other.key == this.key &&
          other.value == this.value);
}

class SyncMetaCompanion extends UpdateCompanion<SyncMetaRow> {
  final Value<String> key;
  final Value<String> value;
  final Value<int> rowid;
  const SyncMetaCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SyncMetaCompanion.insert({
    required String key,
    required String value,
    this.rowid = const Value.absent(),
  })  : key = Value(key),
        value = Value(value);
  static Insertable<SyncMetaRow> custom({
    Expression<String>? key,
    Expression<String>? value,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SyncMetaCompanion copyWith(
      {Value<String>? key, Value<String>? value, Value<int>? rowid}) {
    return SyncMetaCompanion(
      key: key ?? this.key,
      value: value ?? this.value,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SyncMetaCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $CustomersTable extends Customers
    with TableInfo<$CustomersTable, CustomerRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $CustomersTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<int> id = GeneratedColumn<int>(
      'id', aliasedName, false,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
      'name', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _phoneMeta = const VerificationMeta('phone');
  @override
  late final GeneratedColumn<String> phone = GeneratedColumn<String>(
      'phone', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
      'note', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _createdAtMeta =
      const VerificationMeta('createdAt');
  @override
  late final GeneratedColumn<String> createdAt = GeneratedColumn<String>(
      'created_at', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _revMeta = const VerificationMeta('rev');
  @override
  late final GeneratedColumn<int> rev = GeneratedColumn<int>(
      'rev', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(1));
  @override
  List<GeneratedColumn> get $columns => [id, name, phone, note, createdAt, rev];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'customers';
  @override
  VerificationContext validateIntegrity(Insertable<CustomerRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
          _nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('phone')) {
      context.handle(
          _phoneMeta, phone.isAcceptableOrUnknown(data['phone']!, _phoneMeta));
    }
    if (data.containsKey('note')) {
      context.handle(
          _noteMeta, note.isAcceptableOrUnknown(data['note']!, _noteMeta));
    }
    if (data.containsKey('created_at')) {
      context.handle(_createdAtMeta,
          createdAt.isAcceptableOrUnknown(data['created_at']!, _createdAtMeta));
    }
    if (data.containsKey('rev')) {
      context.handle(
          _revMeta, rev.isAcceptableOrUnknown(data['rev']!, _revMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  CustomerRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return CustomerRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}id'])!,
      name: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      phone: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}phone'])!,
      note: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}note']),
      createdAt: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}created_at'])!,
      rev: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}rev'])!,
    );
  }

  @override
  $CustomersTable createAlias(String alias) {
    return $CustomersTable(attachedDatabase, alias);
  }
}

class CustomerRow extends DataClass implements Insertable<CustomerRow> {
  final int id;
  final String name;
  final String phone;
  final String? note;
  final String createdAt;
  final int rev;
  const CustomerRow(
      {required this.id,
      required this.name,
      required this.phone,
      this.note,
      required this.createdAt,
      required this.rev});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<int>(id);
    map['name'] = Variable<String>(name);
    map['phone'] = Variable<String>(phone);
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    map['created_at'] = Variable<String>(createdAt);
    map['rev'] = Variable<int>(rev);
    return map;
  }

  CustomersCompanion toCompanion(bool nullToAbsent) {
    return CustomersCompanion(
      id: Value(id),
      name: Value(name),
      phone: Value(phone),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      createdAt: Value(createdAt),
      rev: Value(rev),
    );
  }

  factory CustomerRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return CustomerRow(
      id: serializer.fromJson<int>(json['id']),
      name: serializer.fromJson<String>(json['name']),
      phone: serializer.fromJson<String>(json['phone']),
      note: serializer.fromJson<String?>(json['note']),
      createdAt: serializer.fromJson<String>(json['createdAt']),
      rev: serializer.fromJson<int>(json['rev']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<int>(id),
      'name': serializer.toJson<String>(name),
      'phone': serializer.toJson<String>(phone),
      'note': serializer.toJson<String?>(note),
      'createdAt': serializer.toJson<String>(createdAt),
      'rev': serializer.toJson<int>(rev),
    };
  }

  CustomerRow copyWith(
          {int? id,
          String? name,
          String? phone,
          Value<String?> note = const Value.absent(),
          String? createdAt,
          int? rev}) =>
      CustomerRow(
        id: id ?? this.id,
        name: name ?? this.name,
        phone: phone ?? this.phone,
        note: note.present ? note.value : this.note,
        createdAt: createdAt ?? this.createdAt,
        rev: rev ?? this.rev,
      );
  CustomerRow copyWithCompanion(CustomersCompanion data) {
    return CustomerRow(
      id: data.id.present ? data.id.value : this.id,
      name: data.name.present ? data.name.value : this.name,
      phone: data.phone.present ? data.phone.value : this.phone,
      note: data.note.present ? data.note.value : this.note,
      createdAt: data.createdAt.present ? data.createdAt.value : this.createdAt,
      rev: data.rev.present ? data.rev.value : this.rev,
    );
  }

  @override
  String toString() {
    return (StringBuffer('CustomerRow(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('phone: $phone, ')
          ..write('note: $note, ')
          ..write('createdAt: $createdAt, ')
          ..write('rev: $rev')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(id, name, phone, note, createdAt, rev);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is CustomerRow &&
          other.id == this.id &&
          other.name == this.name &&
          other.phone == this.phone &&
          other.note == this.note &&
          other.createdAt == this.createdAt &&
          other.rev == this.rev);
}

class CustomersCompanion extends UpdateCompanion<CustomerRow> {
  final Value<int> id;
  final Value<String> name;
  final Value<String> phone;
  final Value<String?> note;
  final Value<String> createdAt;
  final Value<int> rev;
  const CustomersCompanion({
    this.id = const Value.absent(),
    this.name = const Value.absent(),
    this.phone = const Value.absent(),
    this.note = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rev = const Value.absent(),
  });
  CustomersCompanion.insert({
    this.id = const Value.absent(),
    required String name,
    this.phone = const Value.absent(),
    this.note = const Value.absent(),
    this.createdAt = const Value.absent(),
    this.rev = const Value.absent(),
  }) : name = Value(name);
  static Insertable<CustomerRow> custom({
    Expression<int>? id,
    Expression<String>? name,
    Expression<String>? phone,
    Expression<String>? note,
    Expression<String>? createdAt,
    Expression<int>? rev,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (name != null) 'name': name,
      if (phone != null) 'phone': phone,
      if (note != null) 'note': note,
      if (createdAt != null) 'created_at': createdAt,
      if (rev != null) 'rev': rev,
    });
  }

  CustomersCompanion copyWith(
      {Value<int>? id,
      Value<String>? name,
      Value<String>? phone,
      Value<String?>? note,
      Value<String>? createdAt,
      Value<int>? rev}) {
    return CustomersCompanion(
      id: id ?? this.id,
      name: name ?? this.name,
      phone: phone ?? this.phone,
      note: note ?? this.note,
      createdAt: createdAt ?? this.createdAt,
      rev: rev ?? this.rev,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<int>(id.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (phone.present) {
      map['phone'] = Variable<String>(phone.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (createdAt.present) {
      map['created_at'] = Variable<String>(createdAt.value);
    }
    if (rev.present) {
      map['rev'] = Variable<int>(rev.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('CustomersCompanion(')
          ..write('id: $id, ')
          ..write('name: $name, ')
          ..write('phone: $phone, ')
          ..write('note: $note, ')
          ..write('createdAt: $createdAt, ')
          ..write('rev: $rev')
          ..write(')'))
        .toString();
  }
}

class $ShortageNotesTable extends ShortageNotes
    with TableInfo<$ShortageNotesTable, ShortageNoteRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $ShortageNotesTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _idMeta = const VerificationMeta('id');
  @override
  late final GeneratedColumn<String> id = GeneratedColumn<String>(
      'id', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _dateMeta = const VerificationMeta('date');
  @override
  late final GeneratedColumn<String> date = GeneratedColumn<String>(
      'date', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _timeMeta = const VerificationMeta('time');
  @override
  late final GeneratedColumn<String> time = GeneratedColumn<String>(
      'time', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant(''));
  static const VerificationMeta _nameMeta = const VerificationMeta('name');
  @override
  late final GeneratedColumn<String> name = GeneratedColumn<String>(
      'name', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _itemIdMeta = const VerificationMeta('itemId');
  @override
  late final GeneratedColumn<int> itemId = GeneratedColumn<int>(
      'item_id', aliasedName, true,
      type: DriftSqlType.int, requiredDuringInsert: false);
  static const VerificationMeta _sourceMeta = const VerificationMeta('source');
  @override
  late final GeneratedColumn<String> source = GeneratedColumn<String>(
      'source', aliasedName, false,
      type: DriftSqlType.string,
      requiredDuringInsert: false,
      defaultValue: const Constant('manual'));
  static const VerificationMeta _quantityMeta =
      const VerificationMeta('quantity');
  @override
  late final GeneratedColumn<int> quantity = GeneratedColumn<int>(
      'quantity', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(1));
  static const VerificationMeta _noteMeta = const VerificationMeta('note');
  @override
  late final GeneratedColumn<String> note = GeneratedColumn<String>(
      'note', aliasedName, true,
      type: DriftSqlType.string, requiredDuringInsert: false);
  static const VerificationMeta _revMeta = const VerificationMeta('rev');
  @override
  late final GeneratedColumn<int> rev = GeneratedColumn<int>(
      'rev', aliasedName, false,
      type: DriftSqlType.int,
      requiredDuringInsert: false,
      defaultValue: const Constant(1));
  @override
  List<GeneratedColumn> get $columns =>
      [id, date, time, name, itemId, source, quantity, note, rev];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'shortage_notes';
  @override
  VerificationContext validateIntegrity(Insertable<ShortageNoteRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('id')) {
      context.handle(_idMeta, id.isAcceptableOrUnknown(data['id']!, _idMeta));
    } else if (isInserting) {
      context.missing(_idMeta);
    }
    if (data.containsKey('date')) {
      context.handle(
          _dateMeta, date.isAcceptableOrUnknown(data['date']!, _dateMeta));
    } else if (isInserting) {
      context.missing(_dateMeta);
    }
    if (data.containsKey('time')) {
      context.handle(
          _timeMeta, time.isAcceptableOrUnknown(data['time']!, _timeMeta));
    }
    if (data.containsKey('name')) {
      context.handle(
          _nameMeta, name.isAcceptableOrUnknown(data['name']!, _nameMeta));
    } else if (isInserting) {
      context.missing(_nameMeta);
    }
    if (data.containsKey('item_id')) {
      context.handle(_itemIdMeta,
          itemId.isAcceptableOrUnknown(data['item_id']!, _itemIdMeta));
    }
    if (data.containsKey('source')) {
      context.handle(_sourceMeta,
          source.isAcceptableOrUnknown(data['source']!, _sourceMeta));
    }
    if (data.containsKey('quantity')) {
      context.handle(_quantityMeta,
          quantity.isAcceptableOrUnknown(data['quantity']!, _quantityMeta));
    }
    if (data.containsKey('note')) {
      context.handle(
          _noteMeta, note.isAcceptableOrUnknown(data['note']!, _noteMeta));
    }
    if (data.containsKey('rev')) {
      context.handle(
          _revMeta, rev.isAcceptableOrUnknown(data['rev']!, _revMeta));
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {id};
  @override
  ShortageNoteRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return ShortageNoteRow(
      id: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}id'])!,
      date: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}date'])!,
      time: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}time'])!,
      name: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}name'])!,
      itemId: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}item_id']),
      source: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}source'])!,
      quantity: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}quantity'])!,
      note: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}note']),
      rev: attachedDatabase.typeMapping
          .read(DriftSqlType.int, data['${effectivePrefix}rev'])!,
    );
  }

  @override
  $ShortageNotesTable createAlias(String alias) {
    return $ShortageNotesTable(attachedDatabase, alias);
  }
}

class ShortageNoteRow extends DataClass implements Insertable<ShortageNoteRow> {
  final String id;
  final String date;
  final String time;
  final String name;
  final int? itemId;
  final String source;

  /// How many he is short of, and a line he wants to remember with it.
  final int quantity;
  final String? note;
  final int rev;
  const ShortageNoteRow(
      {required this.id,
      required this.date,
      required this.time,
      required this.name,
      this.itemId,
      required this.source,
      required this.quantity,
      this.note,
      required this.rev});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['id'] = Variable<String>(id);
    map['date'] = Variable<String>(date);
    map['time'] = Variable<String>(time);
    map['name'] = Variable<String>(name);
    if (!nullToAbsent || itemId != null) {
      map['item_id'] = Variable<int>(itemId);
    }
    map['source'] = Variable<String>(source);
    map['quantity'] = Variable<int>(quantity);
    if (!nullToAbsent || note != null) {
      map['note'] = Variable<String>(note);
    }
    map['rev'] = Variable<int>(rev);
    return map;
  }

  ShortageNotesCompanion toCompanion(bool nullToAbsent) {
    return ShortageNotesCompanion(
      id: Value(id),
      date: Value(date),
      time: Value(time),
      name: Value(name),
      itemId:
          itemId == null && nullToAbsent ? const Value.absent() : Value(itemId),
      source: Value(source),
      quantity: Value(quantity),
      note: note == null && nullToAbsent ? const Value.absent() : Value(note),
      rev: Value(rev),
    );
  }

  factory ShortageNoteRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return ShortageNoteRow(
      id: serializer.fromJson<String>(json['id']),
      date: serializer.fromJson<String>(json['date']),
      time: serializer.fromJson<String>(json['time']),
      name: serializer.fromJson<String>(json['name']),
      itemId: serializer.fromJson<int?>(json['itemId']),
      source: serializer.fromJson<String>(json['source']),
      quantity: serializer.fromJson<int>(json['quantity']),
      note: serializer.fromJson<String?>(json['note']),
      rev: serializer.fromJson<int>(json['rev']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'id': serializer.toJson<String>(id),
      'date': serializer.toJson<String>(date),
      'time': serializer.toJson<String>(time),
      'name': serializer.toJson<String>(name),
      'itemId': serializer.toJson<int?>(itemId),
      'source': serializer.toJson<String>(source),
      'quantity': serializer.toJson<int>(quantity),
      'note': serializer.toJson<String?>(note),
      'rev': serializer.toJson<int>(rev),
    };
  }

  ShortageNoteRow copyWith(
          {String? id,
          String? date,
          String? time,
          String? name,
          Value<int?> itemId = const Value.absent(),
          String? source,
          int? quantity,
          Value<String?> note = const Value.absent(),
          int? rev}) =>
      ShortageNoteRow(
        id: id ?? this.id,
        date: date ?? this.date,
        time: time ?? this.time,
        name: name ?? this.name,
        itemId: itemId.present ? itemId.value : this.itemId,
        source: source ?? this.source,
        quantity: quantity ?? this.quantity,
        note: note.present ? note.value : this.note,
        rev: rev ?? this.rev,
      );
  ShortageNoteRow copyWithCompanion(ShortageNotesCompanion data) {
    return ShortageNoteRow(
      id: data.id.present ? data.id.value : this.id,
      date: data.date.present ? data.date.value : this.date,
      time: data.time.present ? data.time.value : this.time,
      name: data.name.present ? data.name.value : this.name,
      itemId: data.itemId.present ? data.itemId.value : this.itemId,
      source: data.source.present ? data.source.value : this.source,
      quantity: data.quantity.present ? data.quantity.value : this.quantity,
      note: data.note.present ? data.note.value : this.note,
      rev: data.rev.present ? data.rev.value : this.rev,
    );
  }

  @override
  String toString() {
    return (StringBuffer('ShortageNoteRow(')
          ..write('id: $id, ')
          ..write('date: $date, ')
          ..write('time: $time, ')
          ..write('name: $name, ')
          ..write('itemId: $itemId, ')
          ..write('source: $source, ')
          ..write('quantity: $quantity, ')
          ..write('note: $note, ')
          ..write('rev: $rev')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode =>
      Object.hash(id, date, time, name, itemId, source, quantity, note, rev);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is ShortageNoteRow &&
          other.id == this.id &&
          other.date == this.date &&
          other.time == this.time &&
          other.name == this.name &&
          other.itemId == this.itemId &&
          other.source == this.source &&
          other.quantity == this.quantity &&
          other.note == this.note &&
          other.rev == this.rev);
}

class ShortageNotesCompanion extends UpdateCompanion<ShortageNoteRow> {
  final Value<String> id;
  final Value<String> date;
  final Value<String> time;
  final Value<String> name;
  final Value<int?> itemId;
  final Value<String> source;
  final Value<int> quantity;
  final Value<String?> note;
  final Value<int> rev;
  final Value<int> rowid;
  const ShortageNotesCompanion({
    this.id = const Value.absent(),
    this.date = const Value.absent(),
    this.time = const Value.absent(),
    this.name = const Value.absent(),
    this.itemId = const Value.absent(),
    this.source = const Value.absent(),
    this.quantity = const Value.absent(),
    this.note = const Value.absent(),
    this.rev = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  ShortageNotesCompanion.insert({
    required String id,
    required String date,
    this.time = const Value.absent(),
    required String name,
    this.itemId = const Value.absent(),
    this.source = const Value.absent(),
    this.quantity = const Value.absent(),
    this.note = const Value.absent(),
    this.rev = const Value.absent(),
    this.rowid = const Value.absent(),
  })  : id = Value(id),
        date = Value(date),
        name = Value(name);
  static Insertable<ShortageNoteRow> custom({
    Expression<String>? id,
    Expression<String>? date,
    Expression<String>? time,
    Expression<String>? name,
    Expression<int>? itemId,
    Expression<String>? source,
    Expression<int>? quantity,
    Expression<String>? note,
    Expression<int>? rev,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (id != null) 'id': id,
      if (date != null) 'date': date,
      if (time != null) 'time': time,
      if (name != null) 'name': name,
      if (itemId != null) 'item_id': itemId,
      if (source != null) 'source': source,
      if (quantity != null) 'quantity': quantity,
      if (note != null) 'note': note,
      if (rev != null) 'rev': rev,
      if (rowid != null) 'rowid': rowid,
    });
  }

  ShortageNotesCompanion copyWith(
      {Value<String>? id,
      Value<String>? date,
      Value<String>? time,
      Value<String>? name,
      Value<int?>? itemId,
      Value<String>? source,
      Value<int>? quantity,
      Value<String?>? note,
      Value<int>? rev,
      Value<int>? rowid}) {
    return ShortageNotesCompanion(
      id: id ?? this.id,
      date: date ?? this.date,
      time: time ?? this.time,
      name: name ?? this.name,
      itemId: itemId ?? this.itemId,
      source: source ?? this.source,
      quantity: quantity ?? this.quantity,
      note: note ?? this.note,
      rev: rev ?? this.rev,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (id.present) {
      map['id'] = Variable<String>(id.value);
    }
    if (date.present) {
      map['date'] = Variable<String>(date.value);
    }
    if (time.present) {
      map['time'] = Variable<String>(time.value);
    }
    if (name.present) {
      map['name'] = Variable<String>(name.value);
    }
    if (itemId.present) {
      map['item_id'] = Variable<int>(itemId.value);
    }
    if (source.present) {
      map['source'] = Variable<String>(source.value);
    }
    if (quantity.present) {
      map['quantity'] = Variable<int>(quantity.value);
    }
    if (note.present) {
      map['note'] = Variable<String>(note.value);
    }
    if (rev.present) {
      map['rev'] = Variable<int>(rev.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('ShortageNotesCompanion(')
          ..write('id: $id, ')
          ..write('date: $date, ')
          ..write('time: $time, ')
          ..write('name: $name, ')
          ..write('itemId: $itemId, ')
          ..write('source: $source, ')
          ..write('quantity: $quantity, ')
          ..write('note: $note, ')
          ..write('rev: $rev, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

class $SettingsTable extends Settings
    with TableInfo<$SettingsTable, SettingRow> {
  @override
  final GeneratedDatabase attachedDatabase;
  final String? _alias;
  $SettingsTable(this.attachedDatabase, [this._alias]);
  static const VerificationMeta _keyMeta = const VerificationMeta('key');
  @override
  late final GeneratedColumn<String> key = GeneratedColumn<String>(
      'key', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  static const VerificationMeta _valueMeta = const VerificationMeta('value');
  @override
  late final GeneratedColumn<String> value = GeneratedColumn<String>(
      'value', aliasedName, false,
      type: DriftSqlType.string, requiredDuringInsert: true);
  @override
  List<GeneratedColumn> get $columns => [key, value];
  @override
  String get aliasedName => _alias ?? actualTableName;
  @override
  String get actualTableName => $name;
  static const String $name = 'settings';
  @override
  VerificationContext validateIntegrity(Insertable<SettingRow> instance,
      {bool isInserting = false}) {
    final context = VerificationContext();
    final data = instance.toColumns(true);
    if (data.containsKey('key')) {
      context.handle(
          _keyMeta, key.isAcceptableOrUnknown(data['key']!, _keyMeta));
    } else if (isInserting) {
      context.missing(_keyMeta);
    }
    if (data.containsKey('value')) {
      context.handle(
          _valueMeta, value.isAcceptableOrUnknown(data['value']!, _valueMeta));
    } else if (isInserting) {
      context.missing(_valueMeta);
    }
    return context;
  }

  @override
  Set<GeneratedColumn> get $primaryKey => {key};
  @override
  SettingRow map(Map<String, dynamic> data, {String? tablePrefix}) {
    final effectivePrefix = tablePrefix != null ? '$tablePrefix.' : '';
    return SettingRow(
      key: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}key'])!,
      value: attachedDatabase.typeMapping
          .read(DriftSqlType.string, data['${effectivePrefix}value'])!,
    );
  }

  @override
  $SettingsTable createAlias(String alias) {
    return $SettingsTable(attachedDatabase, alias);
  }
}

class SettingRow extends DataClass implements Insertable<SettingRow> {
  final String key;
  final String value;
  const SettingRow({required this.key, required this.value});
  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    map['key'] = Variable<String>(key);
    map['value'] = Variable<String>(value);
    return map;
  }

  SettingsCompanion toCompanion(bool nullToAbsent) {
    return SettingsCompanion(
      key: Value(key),
      value: Value(value),
    );
  }

  factory SettingRow.fromJson(Map<String, dynamic> json,
      {ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return SettingRow(
      key: serializer.fromJson<String>(json['key']),
      value: serializer.fromJson<String>(json['value']),
    );
  }
  @override
  Map<String, dynamic> toJson({ValueSerializer? serializer}) {
    serializer ??= driftRuntimeOptions.defaultSerializer;
    return <String, dynamic>{
      'key': serializer.toJson<String>(key),
      'value': serializer.toJson<String>(value),
    };
  }

  SettingRow copyWith({String? key, String? value}) => SettingRow(
        key: key ?? this.key,
        value: value ?? this.value,
      );
  SettingRow copyWithCompanion(SettingsCompanion data) {
    return SettingRow(
      key: data.key.present ? data.key.value : this.key,
      value: data.value.present ? data.value.value : this.value,
    );
  }

  @override
  String toString() {
    return (StringBuffer('SettingRow(')
          ..write('key: $key, ')
          ..write('value: $value')
          ..write(')'))
        .toString();
  }

  @override
  int get hashCode => Object.hash(key, value);
  @override
  bool operator ==(Object other) =>
      identical(this, other) ||
      (other is SettingRow &&
          other.key == this.key &&
          other.value == this.value);
}

class SettingsCompanion extends UpdateCompanion<SettingRow> {
  final Value<String> key;
  final Value<String> value;
  final Value<int> rowid;
  const SettingsCompanion({
    this.key = const Value.absent(),
    this.value = const Value.absent(),
    this.rowid = const Value.absent(),
  });
  SettingsCompanion.insert({
    required String key,
    required String value,
    this.rowid = const Value.absent(),
  })  : key = Value(key),
        value = Value(value);
  static Insertable<SettingRow> custom({
    Expression<String>? key,
    Expression<String>? value,
    Expression<int>? rowid,
  }) {
    return RawValuesInsertable({
      if (key != null) 'key': key,
      if (value != null) 'value': value,
      if (rowid != null) 'rowid': rowid,
    });
  }

  SettingsCompanion copyWith(
      {Value<String>? key, Value<String>? value, Value<int>? rowid}) {
    return SettingsCompanion(
      key: key ?? this.key,
      value: value ?? this.value,
      rowid: rowid ?? this.rowid,
    );
  }

  @override
  Map<String, Expression> toColumns(bool nullToAbsent) {
    final map = <String, Expression>{};
    if (key.present) {
      map['key'] = Variable<String>(key.value);
    }
    if (value.present) {
      map['value'] = Variable<String>(value.value);
    }
    if (rowid.present) {
      map['rowid'] = Variable<int>(rowid.value);
    }
    return map;
  }

  @override
  String toString() {
    return (StringBuffer('SettingsCompanion(')
          ..write('key: $key, ')
          ..write('value: $value, ')
          ..write('rowid: $rowid')
          ..write(')'))
        .toString();
  }
}

abstract class _$PharmacyDatabase extends GeneratedDatabase {
  _$PharmacyDatabase(QueryExecutor e) : super(e);
  $PharmacyDatabaseManager get managers => $PharmacyDatabaseManager(this);
  late final $ItemsTable items = $ItemsTable(this);
  late final $VendorsTable vendors = $VendorsTable(this);
  late final $PosTicketsTable posTickets = $PosTicketsTable(this);
  late final $PurchaseInvoicesTable purchaseInvoices =
      $PurchaseInvoicesTable(this);
  late final $ShiftsTable shifts = $ShiftsTable(this);
  late final $StockMovementsTable stockMovements = $StockMovementsTable(this);
  late final $ExpensesTable expenses = $ExpensesTable(this);
  late final $SyncOutboxTable syncOutbox = $SyncOutboxTable(this);
  late final $SyncMetaTable syncMeta = $SyncMetaTable(this);
  late final $CustomersTable customers = $CustomersTable(this);
  late final $ShortageNotesTable shortageNotes = $ShortageNotesTable(this);
  late final $SettingsTable settings = $SettingsTable(this);
  @override
  Iterable<TableInfo<Table, Object?>> get allTables =>
      allSchemaEntities.whereType<TableInfo<Table, Object?>>();
  @override
  List<DatabaseSchemaEntity> get allSchemaEntities => [
        items,
        vendors,
        posTickets,
        purchaseInvoices,
        shifts,
        stockMovements,
        expenses,
        syncOutbox,
        syncMeta,
        customers,
        shortageNotes,
        settings
      ];
}

typedef $$ItemsTableCreateCompanionBuilder = ItemsCompanion Function({
  Value<int> id,
  required String itemCode,
  required String name,
  Value<String?> commercialName,
  Value<int?> catalogId,
  Value<int> parts,
  required Money salesPrice,
  required Money costPrice,
  Value<int> stockPacks,
  Value<int> stockUnits,
  Value<int> minStockAlert,
  Value<String?> expiryDate,
  Value<String?> shelfLocation,
  Value<String?> activeSubstance,
  Value<String?> barcode,
  Value<String?> barcodes,
  Value<String?> nameAr,
  Value<String?> englishName,
  Value<String?> company,
  Value<String?> matchState,
  Value<String?> category,
  Value<String?> form,
  Value<String?> updatedAt,
  Value<bool> hidden,
  Value<int> rev,
});
typedef $$ItemsTableUpdateCompanionBuilder = ItemsCompanion Function({
  Value<int> id,
  Value<String> itemCode,
  Value<String> name,
  Value<String?> commercialName,
  Value<int?> catalogId,
  Value<int> parts,
  Value<Money> salesPrice,
  Value<Money> costPrice,
  Value<int> stockPacks,
  Value<int> stockUnits,
  Value<int> minStockAlert,
  Value<String?> expiryDate,
  Value<String?> shelfLocation,
  Value<String?> activeSubstance,
  Value<String?> barcode,
  Value<String?> barcodes,
  Value<String?> nameAr,
  Value<String?> englishName,
  Value<String?> company,
  Value<String?> matchState,
  Value<String?> category,
  Value<String?> form,
  Value<String?> updatedAt,
  Value<bool> hidden,
  Value<int> rev,
});

class $$ItemsTableFilterComposer
    extends Composer<_$PharmacyDatabase, $ItemsTable> {
  $$ItemsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get itemCode => $composableBuilder(
      column: $table.itemCode, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get commercialName => $composableBuilder(
      column: $table.commercialName,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get catalogId => $composableBuilder(
      column: $table.catalogId, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get parts => $composableBuilder(
      column: $table.parts, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<Money, Money, int> get salesPrice =>
      $composableBuilder(
          column: $table.salesPrice,
          builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<Money, Money, int> get costPrice =>
      $composableBuilder(
          column: $table.costPrice,
          builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<int> get stockPacks => $composableBuilder(
      column: $table.stockPacks, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get stockUnits => $composableBuilder(
      column: $table.stockUnits, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get minStockAlert => $composableBuilder(
      column: $table.minStockAlert, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get expiryDate => $composableBuilder(
      column: $table.expiryDate, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get shelfLocation => $composableBuilder(
      column: $table.shelfLocation, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get activeSubstance => $composableBuilder(
      column: $table.activeSubstance,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get barcode => $composableBuilder(
      column: $table.barcode, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get barcodes => $composableBuilder(
      column: $table.barcodes, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get nameAr => $composableBuilder(
      column: $table.nameAr, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get englishName => $composableBuilder(
      column: $table.englishName, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get company => $composableBuilder(
      column: $table.company, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get matchState => $composableBuilder(
      column: $table.matchState, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get category => $composableBuilder(
      column: $table.category, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get form => $composableBuilder(
      column: $table.form, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get hidden => $composableBuilder(
      column: $table.hidden, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get rev => $composableBuilder(
      column: $table.rev, builder: (column) => ColumnFilters(column));
}

class $$ItemsTableOrderingComposer
    extends Composer<_$PharmacyDatabase, $ItemsTable> {
  $$ItemsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get itemCode => $composableBuilder(
      column: $table.itemCode, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get commercialName => $composableBuilder(
      column: $table.commercialName,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get catalogId => $composableBuilder(
      column: $table.catalogId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get parts => $composableBuilder(
      column: $table.parts, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get salesPrice => $composableBuilder(
      column: $table.salesPrice, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get costPrice => $composableBuilder(
      column: $table.costPrice, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get stockPacks => $composableBuilder(
      column: $table.stockPacks, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get stockUnits => $composableBuilder(
      column: $table.stockUnits, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get minStockAlert => $composableBuilder(
      column: $table.minStockAlert,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get expiryDate => $composableBuilder(
      column: $table.expiryDate, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get shelfLocation => $composableBuilder(
      column: $table.shelfLocation,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get activeSubstance => $composableBuilder(
      column: $table.activeSubstance,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get barcode => $composableBuilder(
      column: $table.barcode, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get barcodes => $composableBuilder(
      column: $table.barcodes, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get nameAr => $composableBuilder(
      column: $table.nameAr, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get englishName => $composableBuilder(
      column: $table.englishName, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get company => $composableBuilder(
      column: $table.company, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get matchState => $composableBuilder(
      column: $table.matchState, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get category => $composableBuilder(
      column: $table.category, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get form => $composableBuilder(
      column: $table.form, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get hidden => $composableBuilder(
      column: $table.hidden, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get rev => $composableBuilder(
      column: $table.rev, builder: (column) => ColumnOrderings(column));
}

class $$ItemsTableAnnotationComposer
    extends Composer<_$PharmacyDatabase, $ItemsTable> {
  $$ItemsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get itemCode =>
      $composableBuilder(column: $table.itemCode, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get commercialName => $composableBuilder(
      column: $table.commercialName, builder: (column) => column);

  GeneratedColumn<int> get catalogId =>
      $composableBuilder(column: $table.catalogId, builder: (column) => column);

  GeneratedColumn<int> get parts =>
      $composableBuilder(column: $table.parts, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Money, int> get salesPrice =>
      $composableBuilder(
          column: $table.salesPrice, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Money, int> get costPrice =>
      $composableBuilder(column: $table.costPrice, builder: (column) => column);

  GeneratedColumn<int> get stockPacks => $composableBuilder(
      column: $table.stockPacks, builder: (column) => column);

  GeneratedColumn<int> get stockUnits => $composableBuilder(
      column: $table.stockUnits, builder: (column) => column);

  GeneratedColumn<int> get minStockAlert => $composableBuilder(
      column: $table.minStockAlert, builder: (column) => column);

  GeneratedColumn<String> get expiryDate => $composableBuilder(
      column: $table.expiryDate, builder: (column) => column);

  GeneratedColumn<String> get shelfLocation => $composableBuilder(
      column: $table.shelfLocation, builder: (column) => column);

  GeneratedColumn<String> get activeSubstance => $composableBuilder(
      column: $table.activeSubstance, builder: (column) => column);

  GeneratedColumn<String> get barcode =>
      $composableBuilder(column: $table.barcode, builder: (column) => column);

  GeneratedColumn<String> get barcodes =>
      $composableBuilder(column: $table.barcodes, builder: (column) => column);

  GeneratedColumn<String> get nameAr =>
      $composableBuilder(column: $table.nameAr, builder: (column) => column);

  GeneratedColumn<String> get englishName => $composableBuilder(
      column: $table.englishName, builder: (column) => column);

  GeneratedColumn<String> get company =>
      $composableBuilder(column: $table.company, builder: (column) => column);

  GeneratedColumn<String> get matchState => $composableBuilder(
      column: $table.matchState, builder: (column) => column);

  GeneratedColumn<String> get category =>
      $composableBuilder(column: $table.category, builder: (column) => column);

  GeneratedColumn<String> get form =>
      $composableBuilder(column: $table.form, builder: (column) => column);

  GeneratedColumn<String> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<bool> get hidden =>
      $composableBuilder(column: $table.hidden, builder: (column) => column);

  GeneratedColumn<int> get rev =>
      $composableBuilder(column: $table.rev, builder: (column) => column);
}

class $$ItemsTableTableManager extends RootTableManager<
    _$PharmacyDatabase,
    $ItemsTable,
    ItemRow,
    $$ItemsTableFilterComposer,
    $$ItemsTableOrderingComposer,
    $$ItemsTableAnnotationComposer,
    $$ItemsTableCreateCompanionBuilder,
    $$ItemsTableUpdateCompanionBuilder,
    (ItemRow, BaseReferences<_$PharmacyDatabase, $ItemsTable, ItemRow>),
    ItemRow,
    PrefetchHooks Function()> {
  $$ItemsTableTableManager(_$PharmacyDatabase db, $ItemsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ItemsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ItemsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ItemsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String> itemCode = const Value.absent(),
            Value<String> name = const Value.absent(),
            Value<String?> commercialName = const Value.absent(),
            Value<int?> catalogId = const Value.absent(),
            Value<int> parts = const Value.absent(),
            Value<Money> salesPrice = const Value.absent(),
            Value<Money> costPrice = const Value.absent(),
            Value<int> stockPacks = const Value.absent(),
            Value<int> stockUnits = const Value.absent(),
            Value<int> minStockAlert = const Value.absent(),
            Value<String?> expiryDate = const Value.absent(),
            Value<String?> shelfLocation = const Value.absent(),
            Value<String?> activeSubstance = const Value.absent(),
            Value<String?> barcode = const Value.absent(),
            Value<String?> barcodes = const Value.absent(),
            Value<String?> nameAr = const Value.absent(),
            Value<String?> englishName = const Value.absent(),
            Value<String?> company = const Value.absent(),
            Value<String?> matchState = const Value.absent(),
            Value<String?> category = const Value.absent(),
            Value<String?> form = const Value.absent(),
            Value<String?> updatedAt = const Value.absent(),
            Value<bool> hidden = const Value.absent(),
            Value<int> rev = const Value.absent(),
          }) =>
              ItemsCompanion(
            id: id,
            itemCode: itemCode,
            name: name,
            commercialName: commercialName,
            catalogId: catalogId,
            parts: parts,
            salesPrice: salesPrice,
            costPrice: costPrice,
            stockPacks: stockPacks,
            stockUnits: stockUnits,
            minStockAlert: minStockAlert,
            expiryDate: expiryDate,
            shelfLocation: shelfLocation,
            activeSubstance: activeSubstance,
            barcode: barcode,
            barcodes: barcodes,
            nameAr: nameAr,
            englishName: englishName,
            company: company,
            matchState: matchState,
            category: category,
            form: form,
            updatedAt: updatedAt,
            hidden: hidden,
            rev: rev,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required String itemCode,
            required String name,
            Value<String?> commercialName = const Value.absent(),
            Value<int?> catalogId = const Value.absent(),
            Value<int> parts = const Value.absent(),
            required Money salesPrice,
            required Money costPrice,
            Value<int> stockPacks = const Value.absent(),
            Value<int> stockUnits = const Value.absent(),
            Value<int> minStockAlert = const Value.absent(),
            Value<String?> expiryDate = const Value.absent(),
            Value<String?> shelfLocation = const Value.absent(),
            Value<String?> activeSubstance = const Value.absent(),
            Value<String?> barcode = const Value.absent(),
            Value<String?> barcodes = const Value.absent(),
            Value<String?> nameAr = const Value.absent(),
            Value<String?> englishName = const Value.absent(),
            Value<String?> company = const Value.absent(),
            Value<String?> matchState = const Value.absent(),
            Value<String?> category = const Value.absent(),
            Value<String?> form = const Value.absent(),
            Value<String?> updatedAt = const Value.absent(),
            Value<bool> hidden = const Value.absent(),
            Value<int> rev = const Value.absent(),
          }) =>
              ItemsCompanion.insert(
            id: id,
            itemCode: itemCode,
            name: name,
            commercialName: commercialName,
            catalogId: catalogId,
            parts: parts,
            salesPrice: salesPrice,
            costPrice: costPrice,
            stockPacks: stockPacks,
            stockUnits: stockUnits,
            minStockAlert: minStockAlert,
            expiryDate: expiryDate,
            shelfLocation: shelfLocation,
            activeSubstance: activeSubstance,
            barcode: barcode,
            barcodes: barcodes,
            nameAr: nameAr,
            englishName: englishName,
            company: company,
            matchState: matchState,
            category: category,
            form: form,
            updatedAt: updatedAt,
            hidden: hidden,
            rev: rev,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$ItemsTableProcessedTableManager = ProcessedTableManager<
    _$PharmacyDatabase,
    $ItemsTable,
    ItemRow,
    $$ItemsTableFilterComposer,
    $$ItemsTableOrderingComposer,
    $$ItemsTableAnnotationComposer,
    $$ItemsTableCreateCompanionBuilder,
    $$ItemsTableUpdateCompanionBuilder,
    (ItemRow, BaseReferences<_$PharmacyDatabase, $ItemsTable, ItemRow>),
    ItemRow,
    PrefetchHooks Function()>;
typedef $$VendorsTableCreateCompanionBuilder = VendorsCompanion Function({
  Value<int> id,
  required String name,
  Value<String> shortname,
  Value<String> telephone,
  Value<String> type,
  Value<String?> address,
  Value<int> tradeDiscount,
  Value<int> extraDiscount,
  Value<String?> notes,
  Value<bool> active,
  Value<Money> minimumOrder,
  Value<int> paymentTermsDays,
  Value<String?> updatedAt,
  Value<int> rev,
});
typedef $$VendorsTableUpdateCompanionBuilder = VendorsCompanion Function({
  Value<int> id,
  Value<String> name,
  Value<String> shortname,
  Value<String> telephone,
  Value<String> type,
  Value<String?> address,
  Value<int> tradeDiscount,
  Value<int> extraDiscount,
  Value<String?> notes,
  Value<bool> active,
  Value<Money> minimumOrder,
  Value<int> paymentTermsDays,
  Value<String?> updatedAt,
  Value<int> rev,
});

class $$VendorsTableFilterComposer
    extends Composer<_$PharmacyDatabase, $VendorsTable> {
  $$VendorsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get shortname => $composableBuilder(
      column: $table.shortname, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get telephone => $composableBuilder(
      column: $table.telephone, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get type => $composableBuilder(
      column: $table.type, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get address => $composableBuilder(
      column: $table.address, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get tradeDiscount => $composableBuilder(
      column: $table.tradeDiscount, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get extraDiscount => $composableBuilder(
      column: $table.extraDiscount, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get notes => $composableBuilder(
      column: $table.notes, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get active => $composableBuilder(
      column: $table.active, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<Money, Money, int> get minimumOrder =>
      $composableBuilder(
          column: $table.minimumOrder,
          builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<int> get paymentTermsDays => $composableBuilder(
      column: $table.paymentTermsDays,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get rev => $composableBuilder(
      column: $table.rev, builder: (column) => ColumnFilters(column));
}

class $$VendorsTableOrderingComposer
    extends Composer<_$PharmacyDatabase, $VendorsTable> {
  $$VendorsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get shortname => $composableBuilder(
      column: $table.shortname, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get telephone => $composableBuilder(
      column: $table.telephone, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get type => $composableBuilder(
      column: $table.type, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get address => $composableBuilder(
      column: $table.address, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get tradeDiscount => $composableBuilder(
      column: $table.tradeDiscount,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get extraDiscount => $composableBuilder(
      column: $table.extraDiscount,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get notes => $composableBuilder(
      column: $table.notes, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get active => $composableBuilder(
      column: $table.active, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get minimumOrder => $composableBuilder(
      column: $table.minimumOrder,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get paymentTermsDays => $composableBuilder(
      column: $table.paymentTermsDays,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get updatedAt => $composableBuilder(
      column: $table.updatedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get rev => $composableBuilder(
      column: $table.rev, builder: (column) => ColumnOrderings(column));
}

class $$VendorsTableAnnotationComposer
    extends Composer<_$PharmacyDatabase, $VendorsTable> {
  $$VendorsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get shortname =>
      $composableBuilder(column: $table.shortname, builder: (column) => column);

  GeneratedColumn<String> get telephone =>
      $composableBuilder(column: $table.telephone, builder: (column) => column);

  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<String> get address =>
      $composableBuilder(column: $table.address, builder: (column) => column);

  GeneratedColumn<int> get tradeDiscount => $composableBuilder(
      column: $table.tradeDiscount, builder: (column) => column);

  GeneratedColumn<int> get extraDiscount => $composableBuilder(
      column: $table.extraDiscount, builder: (column) => column);

  GeneratedColumn<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => column);

  GeneratedColumn<bool> get active =>
      $composableBuilder(column: $table.active, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Money, int> get minimumOrder =>
      $composableBuilder(
          column: $table.minimumOrder, builder: (column) => column);

  GeneratedColumn<int> get paymentTermsDays => $composableBuilder(
      column: $table.paymentTermsDays, builder: (column) => column);

  GeneratedColumn<String> get updatedAt =>
      $composableBuilder(column: $table.updatedAt, builder: (column) => column);

  GeneratedColumn<int> get rev =>
      $composableBuilder(column: $table.rev, builder: (column) => column);
}

class $$VendorsTableTableManager extends RootTableManager<
    _$PharmacyDatabase,
    $VendorsTable,
    VendorRow,
    $$VendorsTableFilterComposer,
    $$VendorsTableOrderingComposer,
    $$VendorsTableAnnotationComposer,
    $$VendorsTableCreateCompanionBuilder,
    $$VendorsTableUpdateCompanionBuilder,
    (VendorRow, BaseReferences<_$PharmacyDatabase, $VendorsTable, VendorRow>),
    VendorRow,
    PrefetchHooks Function()> {
  $$VendorsTableTableManager(_$PharmacyDatabase db, $VendorsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$VendorsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$VendorsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$VendorsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String> name = const Value.absent(),
            Value<String> shortname = const Value.absent(),
            Value<String> telephone = const Value.absent(),
            Value<String> type = const Value.absent(),
            Value<String?> address = const Value.absent(),
            Value<int> tradeDiscount = const Value.absent(),
            Value<int> extraDiscount = const Value.absent(),
            Value<String?> notes = const Value.absent(),
            Value<bool> active = const Value.absent(),
            Value<Money> minimumOrder = const Value.absent(),
            Value<int> paymentTermsDays = const Value.absent(),
            Value<String?> updatedAt = const Value.absent(),
            Value<int> rev = const Value.absent(),
          }) =>
              VendorsCompanion(
            id: id,
            name: name,
            shortname: shortname,
            telephone: telephone,
            type: type,
            address: address,
            tradeDiscount: tradeDiscount,
            extraDiscount: extraDiscount,
            notes: notes,
            active: active,
            minimumOrder: minimumOrder,
            paymentTermsDays: paymentTermsDays,
            updatedAt: updatedAt,
            rev: rev,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required String name,
            Value<String> shortname = const Value.absent(),
            Value<String> telephone = const Value.absent(),
            Value<String> type = const Value.absent(),
            Value<String?> address = const Value.absent(),
            Value<int> tradeDiscount = const Value.absent(),
            Value<int> extraDiscount = const Value.absent(),
            Value<String?> notes = const Value.absent(),
            Value<bool> active = const Value.absent(),
            Value<Money> minimumOrder = const Value.absent(),
            Value<int> paymentTermsDays = const Value.absent(),
            Value<String?> updatedAt = const Value.absent(),
            Value<int> rev = const Value.absent(),
          }) =>
              VendorsCompanion.insert(
            id: id,
            name: name,
            shortname: shortname,
            telephone: telephone,
            type: type,
            address: address,
            tradeDiscount: tradeDiscount,
            extraDiscount: extraDiscount,
            notes: notes,
            active: active,
            minimumOrder: minimumOrder,
            paymentTermsDays: paymentTermsDays,
            updatedAt: updatedAt,
            rev: rev,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$VendorsTableProcessedTableManager = ProcessedTableManager<
    _$PharmacyDatabase,
    $VendorsTable,
    VendorRow,
    $$VendorsTableFilterComposer,
    $$VendorsTableOrderingComposer,
    $$VendorsTableAnnotationComposer,
    $$VendorsTableCreateCompanionBuilder,
    $$VendorsTableUpdateCompanionBuilder,
    (VendorRow, BaseReferences<_$PharmacyDatabase, $VendorsTable, VendorRow>),
    VendorRow,
    PrefetchHooks Function()>;
typedef $$PosTicketsTableCreateCompanionBuilder = PosTicketsCompanion Function({
  required String id,
  Value<String?> ticketNumber,
  Value<String?> date,
  Value<String?> dateIso,
  Value<String?> time,
  Value<String> type,
  Value<String?> cashier,
  Value<int?> shiftId,
  Value<String?> originalTicketId,
  Value<String?> customerName,
  Value<String?> customerPhone,
  Value<String?> deliveryAddress,
  Value<Money> deliveryFee,
  Value<Money> subtotal,
  Value<Money> discount,
  Value<Money> grandTotal,
  Value<Money> paidAmount,
  Value<Money> changeAmount,
  Value<String> paymentMethod,
  Value<String> status,
  Value<String> lines,
  Value<String?> createdAt,
  Value<String?> syncedAt,
  Value<int> rev,
  Value<int> rowid,
});
typedef $$PosTicketsTableUpdateCompanionBuilder = PosTicketsCompanion Function({
  Value<String> id,
  Value<String?> ticketNumber,
  Value<String?> date,
  Value<String?> dateIso,
  Value<String?> time,
  Value<String> type,
  Value<String?> cashier,
  Value<int?> shiftId,
  Value<String?> originalTicketId,
  Value<String?> customerName,
  Value<String?> customerPhone,
  Value<String?> deliveryAddress,
  Value<Money> deliveryFee,
  Value<Money> subtotal,
  Value<Money> discount,
  Value<Money> grandTotal,
  Value<Money> paidAmount,
  Value<Money> changeAmount,
  Value<String> paymentMethod,
  Value<String> status,
  Value<String> lines,
  Value<String?> createdAt,
  Value<String?> syncedAt,
  Value<int> rev,
  Value<int> rowid,
});

class $$PosTicketsTableFilterComposer
    extends Composer<_$PharmacyDatabase, $PosTicketsTable> {
  $$PosTicketsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get ticketNumber => $composableBuilder(
      column: $table.ticketNumber, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get date => $composableBuilder(
      column: $table.date, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get dateIso => $composableBuilder(
      column: $table.dateIso, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get time => $composableBuilder(
      column: $table.time, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get type => $composableBuilder(
      column: $table.type, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get cashier => $composableBuilder(
      column: $table.cashier, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get shiftId => $composableBuilder(
      column: $table.shiftId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get originalTicketId => $composableBuilder(
      column: $table.originalTicketId,
      builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get customerName => $composableBuilder(
      column: $table.customerName, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get customerPhone => $composableBuilder(
      column: $table.customerPhone, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get deliveryAddress => $composableBuilder(
      column: $table.deliveryAddress,
      builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<Money, Money, int> get deliveryFee =>
      $composableBuilder(
          column: $table.deliveryFee,
          builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<Money, Money, int> get subtotal =>
      $composableBuilder(
          column: $table.subtotal,
          builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<Money, Money, int> get discount =>
      $composableBuilder(
          column: $table.discount,
          builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<Money, Money, int> get grandTotal =>
      $composableBuilder(
          column: $table.grandTotal,
          builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<Money, Money, int> get paidAmount =>
      $composableBuilder(
          column: $table.paidAmount,
          builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<Money, Money, int> get changeAmount =>
      $composableBuilder(
          column: $table.changeAmount,
          builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<String> get paymentMethod => $composableBuilder(
      column: $table.paymentMethod, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get status => $composableBuilder(
      column: $table.status, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get lines => $composableBuilder(
      column: $table.lines, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get syncedAt => $composableBuilder(
      column: $table.syncedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get rev => $composableBuilder(
      column: $table.rev, builder: (column) => ColumnFilters(column));
}

class $$PosTicketsTableOrderingComposer
    extends Composer<_$PharmacyDatabase, $PosTicketsTable> {
  $$PosTicketsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get ticketNumber => $composableBuilder(
      column: $table.ticketNumber,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get date => $composableBuilder(
      column: $table.date, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get dateIso => $composableBuilder(
      column: $table.dateIso, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get time => $composableBuilder(
      column: $table.time, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get type => $composableBuilder(
      column: $table.type, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get cashier => $composableBuilder(
      column: $table.cashier, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get shiftId => $composableBuilder(
      column: $table.shiftId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get originalTicketId => $composableBuilder(
      column: $table.originalTicketId,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get customerName => $composableBuilder(
      column: $table.customerName,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get customerPhone => $composableBuilder(
      column: $table.customerPhone,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get deliveryAddress => $composableBuilder(
      column: $table.deliveryAddress,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get deliveryFee => $composableBuilder(
      column: $table.deliveryFee, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get subtotal => $composableBuilder(
      column: $table.subtotal, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get discount => $composableBuilder(
      column: $table.discount, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get grandTotal => $composableBuilder(
      column: $table.grandTotal, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get paidAmount => $composableBuilder(
      column: $table.paidAmount, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get changeAmount => $composableBuilder(
      column: $table.changeAmount,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get paymentMethod => $composableBuilder(
      column: $table.paymentMethod,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get status => $composableBuilder(
      column: $table.status, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get lines => $composableBuilder(
      column: $table.lines, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get syncedAt => $composableBuilder(
      column: $table.syncedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get rev => $composableBuilder(
      column: $table.rev, builder: (column) => ColumnOrderings(column));
}

class $$PosTicketsTableAnnotationComposer
    extends Composer<_$PharmacyDatabase, $PosTicketsTable> {
  $$PosTicketsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get ticketNumber => $composableBuilder(
      column: $table.ticketNumber, builder: (column) => column);

  GeneratedColumn<String> get date =>
      $composableBuilder(column: $table.date, builder: (column) => column);

  GeneratedColumn<String> get dateIso =>
      $composableBuilder(column: $table.dateIso, builder: (column) => column);

  GeneratedColumn<String> get time =>
      $composableBuilder(column: $table.time, builder: (column) => column);

  GeneratedColumn<String> get type =>
      $composableBuilder(column: $table.type, builder: (column) => column);

  GeneratedColumn<String> get cashier =>
      $composableBuilder(column: $table.cashier, builder: (column) => column);

  GeneratedColumn<int> get shiftId =>
      $composableBuilder(column: $table.shiftId, builder: (column) => column);

  GeneratedColumn<String> get originalTicketId => $composableBuilder(
      column: $table.originalTicketId, builder: (column) => column);

  GeneratedColumn<String> get customerName => $composableBuilder(
      column: $table.customerName, builder: (column) => column);

  GeneratedColumn<String> get customerPhone => $composableBuilder(
      column: $table.customerPhone, builder: (column) => column);

  GeneratedColumn<String> get deliveryAddress => $composableBuilder(
      column: $table.deliveryAddress, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Money, int> get deliveryFee =>
      $composableBuilder(
          column: $table.deliveryFee, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Money, int> get subtotal =>
      $composableBuilder(column: $table.subtotal, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Money, int> get discount =>
      $composableBuilder(column: $table.discount, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Money, int> get grandTotal =>
      $composableBuilder(
          column: $table.grandTotal, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Money, int> get paidAmount =>
      $composableBuilder(
          column: $table.paidAmount, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Money, int> get changeAmount =>
      $composableBuilder(
          column: $table.changeAmount, builder: (column) => column);

  GeneratedColumn<String> get paymentMethod => $composableBuilder(
      column: $table.paymentMethod, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get lines =>
      $composableBuilder(column: $table.lines, builder: (column) => column);

  GeneratedColumn<String> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get syncedAt =>
      $composableBuilder(column: $table.syncedAt, builder: (column) => column);

  GeneratedColumn<int> get rev =>
      $composableBuilder(column: $table.rev, builder: (column) => column);
}

class $$PosTicketsTableTableManager extends RootTableManager<
    _$PharmacyDatabase,
    $PosTicketsTable,
    TicketRow,
    $$PosTicketsTableFilterComposer,
    $$PosTicketsTableOrderingComposer,
    $$PosTicketsTableAnnotationComposer,
    $$PosTicketsTableCreateCompanionBuilder,
    $$PosTicketsTableUpdateCompanionBuilder,
    (
      TicketRow,
      BaseReferences<_$PharmacyDatabase, $PosTicketsTable, TicketRow>
    ),
    TicketRow,
    PrefetchHooks Function()> {
  $$PosTicketsTableTableManager(_$PharmacyDatabase db, $PosTicketsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PosTicketsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PosTicketsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PosTicketsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String?> ticketNumber = const Value.absent(),
            Value<String?> date = const Value.absent(),
            Value<String?> dateIso = const Value.absent(),
            Value<String?> time = const Value.absent(),
            Value<String> type = const Value.absent(),
            Value<String?> cashier = const Value.absent(),
            Value<int?> shiftId = const Value.absent(),
            Value<String?> originalTicketId = const Value.absent(),
            Value<String?> customerName = const Value.absent(),
            Value<String?> customerPhone = const Value.absent(),
            Value<String?> deliveryAddress = const Value.absent(),
            Value<Money> deliveryFee = const Value.absent(),
            Value<Money> subtotal = const Value.absent(),
            Value<Money> discount = const Value.absent(),
            Value<Money> grandTotal = const Value.absent(),
            Value<Money> paidAmount = const Value.absent(),
            Value<Money> changeAmount = const Value.absent(),
            Value<String> paymentMethod = const Value.absent(),
            Value<String> status = const Value.absent(),
            Value<String> lines = const Value.absent(),
            Value<String?> createdAt = const Value.absent(),
            Value<String?> syncedAt = const Value.absent(),
            Value<int> rev = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              PosTicketsCompanion(
            id: id,
            ticketNumber: ticketNumber,
            date: date,
            dateIso: dateIso,
            time: time,
            type: type,
            cashier: cashier,
            shiftId: shiftId,
            originalTicketId: originalTicketId,
            customerName: customerName,
            customerPhone: customerPhone,
            deliveryAddress: deliveryAddress,
            deliveryFee: deliveryFee,
            subtotal: subtotal,
            discount: discount,
            grandTotal: grandTotal,
            paidAmount: paidAmount,
            changeAmount: changeAmount,
            paymentMethod: paymentMethod,
            status: status,
            lines: lines,
            createdAt: createdAt,
            syncedAt: syncedAt,
            rev: rev,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            Value<String?> ticketNumber = const Value.absent(),
            Value<String?> date = const Value.absent(),
            Value<String?> dateIso = const Value.absent(),
            Value<String?> time = const Value.absent(),
            Value<String> type = const Value.absent(),
            Value<String?> cashier = const Value.absent(),
            Value<int?> shiftId = const Value.absent(),
            Value<String?> originalTicketId = const Value.absent(),
            Value<String?> customerName = const Value.absent(),
            Value<String?> customerPhone = const Value.absent(),
            Value<String?> deliveryAddress = const Value.absent(),
            Value<Money> deliveryFee = const Value.absent(),
            Value<Money> subtotal = const Value.absent(),
            Value<Money> discount = const Value.absent(),
            Value<Money> grandTotal = const Value.absent(),
            Value<Money> paidAmount = const Value.absent(),
            Value<Money> changeAmount = const Value.absent(),
            Value<String> paymentMethod = const Value.absent(),
            Value<String> status = const Value.absent(),
            Value<String> lines = const Value.absent(),
            Value<String?> createdAt = const Value.absent(),
            Value<String?> syncedAt = const Value.absent(),
            Value<int> rev = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              PosTicketsCompanion.insert(
            id: id,
            ticketNumber: ticketNumber,
            date: date,
            dateIso: dateIso,
            time: time,
            type: type,
            cashier: cashier,
            shiftId: shiftId,
            originalTicketId: originalTicketId,
            customerName: customerName,
            customerPhone: customerPhone,
            deliveryAddress: deliveryAddress,
            deliveryFee: deliveryFee,
            subtotal: subtotal,
            discount: discount,
            grandTotal: grandTotal,
            paidAmount: paidAmount,
            changeAmount: changeAmount,
            paymentMethod: paymentMethod,
            status: status,
            lines: lines,
            createdAt: createdAt,
            syncedAt: syncedAt,
            rev: rev,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$PosTicketsTableProcessedTableManager = ProcessedTableManager<
    _$PharmacyDatabase,
    $PosTicketsTable,
    TicketRow,
    $$PosTicketsTableFilterComposer,
    $$PosTicketsTableOrderingComposer,
    $$PosTicketsTableAnnotationComposer,
    $$PosTicketsTableCreateCompanionBuilder,
    $$PosTicketsTableUpdateCompanionBuilder,
    (
      TicketRow,
      BaseReferences<_$PharmacyDatabase, $PosTicketsTable, TicketRow>
    ),
    TicketRow,
    PrefetchHooks Function()>;
typedef $$PurchaseInvoicesTableCreateCompanionBuilder
    = PurchaseInvoicesCompanion Function({
  required String id,
  Value<String?> invoiceNumber,
  Value<int?> vendorId,
  Value<String?> vendorName,
  Value<String?> vendorPhone,
  Value<String?> date,
  Value<String?> dateIso,
  Value<String?> time,
  Value<Money> subtotal,
  Value<Money> taxAmount,
  Value<Money> discountAmount,
  Value<Money> grandTotal,
  Value<String> status,
  Value<bool> isReturned,
  Value<String> lines,
  Value<String?> notes,
  Value<String?> createdAt,
  Value<String?> syncedAt,
  Value<int> rev,
  Value<int> rowid,
});
typedef $$PurchaseInvoicesTableUpdateCompanionBuilder
    = PurchaseInvoicesCompanion Function({
  Value<String> id,
  Value<String?> invoiceNumber,
  Value<int?> vendorId,
  Value<String?> vendorName,
  Value<String?> vendorPhone,
  Value<String?> date,
  Value<String?> dateIso,
  Value<String?> time,
  Value<Money> subtotal,
  Value<Money> taxAmount,
  Value<Money> discountAmount,
  Value<Money> grandTotal,
  Value<String> status,
  Value<bool> isReturned,
  Value<String> lines,
  Value<String?> notes,
  Value<String?> createdAt,
  Value<String?> syncedAt,
  Value<int> rev,
  Value<int> rowid,
});

class $$PurchaseInvoicesTableFilterComposer
    extends Composer<_$PharmacyDatabase, $PurchaseInvoicesTable> {
  $$PurchaseInvoicesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get invoiceNumber => $composableBuilder(
      column: $table.invoiceNumber, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get vendorId => $composableBuilder(
      column: $table.vendorId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get vendorName => $composableBuilder(
      column: $table.vendorName, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get vendorPhone => $composableBuilder(
      column: $table.vendorPhone, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get date => $composableBuilder(
      column: $table.date, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get dateIso => $composableBuilder(
      column: $table.dateIso, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get time => $composableBuilder(
      column: $table.time, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<Money, Money, int> get subtotal =>
      $composableBuilder(
          column: $table.subtotal,
          builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<Money, Money, int> get taxAmount =>
      $composableBuilder(
          column: $table.taxAmount,
          builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<Money, Money, int> get discountAmount =>
      $composableBuilder(
          column: $table.discountAmount,
          builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<Money, Money, int> get grandTotal =>
      $composableBuilder(
          column: $table.grandTotal,
          builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<String> get status => $composableBuilder(
      column: $table.status, builder: (column) => ColumnFilters(column));

  ColumnFilters<bool> get isReturned => $composableBuilder(
      column: $table.isReturned, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get lines => $composableBuilder(
      column: $table.lines, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get notes => $composableBuilder(
      column: $table.notes, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get syncedAt => $composableBuilder(
      column: $table.syncedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get rev => $composableBuilder(
      column: $table.rev, builder: (column) => ColumnFilters(column));
}

class $$PurchaseInvoicesTableOrderingComposer
    extends Composer<_$PharmacyDatabase, $PurchaseInvoicesTable> {
  $$PurchaseInvoicesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get invoiceNumber => $composableBuilder(
      column: $table.invoiceNumber,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get vendorId => $composableBuilder(
      column: $table.vendorId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get vendorName => $composableBuilder(
      column: $table.vendorName, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get vendorPhone => $composableBuilder(
      column: $table.vendorPhone, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get date => $composableBuilder(
      column: $table.date, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get dateIso => $composableBuilder(
      column: $table.dateIso, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get time => $composableBuilder(
      column: $table.time, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get subtotal => $composableBuilder(
      column: $table.subtotal, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get taxAmount => $composableBuilder(
      column: $table.taxAmount, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get discountAmount => $composableBuilder(
      column: $table.discountAmount,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get grandTotal => $composableBuilder(
      column: $table.grandTotal, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get status => $composableBuilder(
      column: $table.status, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<bool> get isReturned => $composableBuilder(
      column: $table.isReturned, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get lines => $composableBuilder(
      column: $table.lines, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get notes => $composableBuilder(
      column: $table.notes, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get syncedAt => $composableBuilder(
      column: $table.syncedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get rev => $composableBuilder(
      column: $table.rev, builder: (column) => ColumnOrderings(column));
}

class $$PurchaseInvoicesTableAnnotationComposer
    extends Composer<_$PharmacyDatabase, $PurchaseInvoicesTable> {
  $$PurchaseInvoicesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get invoiceNumber => $composableBuilder(
      column: $table.invoiceNumber, builder: (column) => column);

  GeneratedColumn<int> get vendorId =>
      $composableBuilder(column: $table.vendorId, builder: (column) => column);

  GeneratedColumn<String> get vendorName => $composableBuilder(
      column: $table.vendorName, builder: (column) => column);

  GeneratedColumn<String> get vendorPhone => $composableBuilder(
      column: $table.vendorPhone, builder: (column) => column);

  GeneratedColumn<String> get date =>
      $composableBuilder(column: $table.date, builder: (column) => column);

  GeneratedColumn<String> get dateIso =>
      $composableBuilder(column: $table.dateIso, builder: (column) => column);

  GeneratedColumn<String> get time =>
      $composableBuilder(column: $table.time, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Money, int> get subtotal =>
      $composableBuilder(column: $table.subtotal, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Money, int> get taxAmount =>
      $composableBuilder(column: $table.taxAmount, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Money, int> get discountAmount =>
      $composableBuilder(
          column: $table.discountAmount, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Money, int> get grandTotal =>
      $composableBuilder(
          column: $table.grandTotal, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<bool> get isReturned => $composableBuilder(
      column: $table.isReturned, builder: (column) => column);

  GeneratedColumn<String> get lines =>
      $composableBuilder(column: $table.lines, builder: (column) => column);

  GeneratedColumn<String> get notes =>
      $composableBuilder(column: $table.notes, builder: (column) => column);

  GeneratedColumn<String> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get syncedAt =>
      $composableBuilder(column: $table.syncedAt, builder: (column) => column);

  GeneratedColumn<int> get rev =>
      $composableBuilder(column: $table.rev, builder: (column) => column);
}

class $$PurchaseInvoicesTableTableManager extends RootTableManager<
    _$PharmacyDatabase,
    $PurchaseInvoicesTable,
    PurchaseRow,
    $$PurchaseInvoicesTableFilterComposer,
    $$PurchaseInvoicesTableOrderingComposer,
    $$PurchaseInvoicesTableAnnotationComposer,
    $$PurchaseInvoicesTableCreateCompanionBuilder,
    $$PurchaseInvoicesTableUpdateCompanionBuilder,
    (
      PurchaseRow,
      BaseReferences<_$PharmacyDatabase, $PurchaseInvoicesTable, PurchaseRow>
    ),
    PurchaseRow,
    PrefetchHooks Function()> {
  $$PurchaseInvoicesTableTableManager(
      _$PharmacyDatabase db, $PurchaseInvoicesTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$PurchaseInvoicesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$PurchaseInvoicesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$PurchaseInvoicesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String?> invoiceNumber = const Value.absent(),
            Value<int?> vendorId = const Value.absent(),
            Value<String?> vendorName = const Value.absent(),
            Value<String?> vendorPhone = const Value.absent(),
            Value<String?> date = const Value.absent(),
            Value<String?> dateIso = const Value.absent(),
            Value<String?> time = const Value.absent(),
            Value<Money> subtotal = const Value.absent(),
            Value<Money> taxAmount = const Value.absent(),
            Value<Money> discountAmount = const Value.absent(),
            Value<Money> grandTotal = const Value.absent(),
            Value<String> status = const Value.absent(),
            Value<bool> isReturned = const Value.absent(),
            Value<String> lines = const Value.absent(),
            Value<String?> notes = const Value.absent(),
            Value<String?> createdAt = const Value.absent(),
            Value<String?> syncedAt = const Value.absent(),
            Value<int> rev = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              PurchaseInvoicesCompanion(
            id: id,
            invoiceNumber: invoiceNumber,
            vendorId: vendorId,
            vendorName: vendorName,
            vendorPhone: vendorPhone,
            date: date,
            dateIso: dateIso,
            time: time,
            subtotal: subtotal,
            taxAmount: taxAmount,
            discountAmount: discountAmount,
            grandTotal: grandTotal,
            status: status,
            isReturned: isReturned,
            lines: lines,
            notes: notes,
            createdAt: createdAt,
            syncedAt: syncedAt,
            rev: rev,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            Value<String?> invoiceNumber = const Value.absent(),
            Value<int?> vendorId = const Value.absent(),
            Value<String?> vendorName = const Value.absent(),
            Value<String?> vendorPhone = const Value.absent(),
            Value<String?> date = const Value.absent(),
            Value<String?> dateIso = const Value.absent(),
            Value<String?> time = const Value.absent(),
            Value<Money> subtotal = const Value.absent(),
            Value<Money> taxAmount = const Value.absent(),
            Value<Money> discountAmount = const Value.absent(),
            Value<Money> grandTotal = const Value.absent(),
            Value<String> status = const Value.absent(),
            Value<bool> isReturned = const Value.absent(),
            Value<String> lines = const Value.absent(),
            Value<String?> notes = const Value.absent(),
            Value<String?> createdAt = const Value.absent(),
            Value<String?> syncedAt = const Value.absent(),
            Value<int> rev = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              PurchaseInvoicesCompanion.insert(
            id: id,
            invoiceNumber: invoiceNumber,
            vendorId: vendorId,
            vendorName: vendorName,
            vendorPhone: vendorPhone,
            date: date,
            dateIso: dateIso,
            time: time,
            subtotal: subtotal,
            taxAmount: taxAmount,
            discountAmount: discountAmount,
            grandTotal: grandTotal,
            status: status,
            isReturned: isReturned,
            lines: lines,
            notes: notes,
            createdAt: createdAt,
            syncedAt: syncedAt,
            rev: rev,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$PurchaseInvoicesTableProcessedTableManager = ProcessedTableManager<
    _$PharmacyDatabase,
    $PurchaseInvoicesTable,
    PurchaseRow,
    $$PurchaseInvoicesTableFilterComposer,
    $$PurchaseInvoicesTableOrderingComposer,
    $$PurchaseInvoicesTableAnnotationComposer,
    $$PurchaseInvoicesTableCreateCompanionBuilder,
    $$PurchaseInvoicesTableUpdateCompanionBuilder,
    (
      PurchaseRow,
      BaseReferences<_$PharmacyDatabase, $PurchaseInvoicesTable, PurchaseRow>
    ),
    PurchaseRow,
    PrefetchHooks Function()>;
typedef $$ShiftsTableCreateCompanionBuilder = ShiftsCompanion Function({
  required String id,
  required int shiftNumber,
  Value<String?> cashierName,
  Value<String?> startTime,
  Value<String?> endTime,
  Value<Money> openingBalance,
  Value<Money?> closingBalance,
  Value<Money> totalSales,
  Value<String> status,
  Value<String?> date,
  Value<Money> totalReturns,
  Value<Money> totalExpenses,
  Value<Money> expectedCash,
  Value<Money?> actualCash,
  Value<String?> syncedAt,
  Value<int> rev,
  Value<int> rowid,
});
typedef $$ShiftsTableUpdateCompanionBuilder = ShiftsCompanion Function({
  Value<String> id,
  Value<int> shiftNumber,
  Value<String?> cashierName,
  Value<String?> startTime,
  Value<String?> endTime,
  Value<Money> openingBalance,
  Value<Money?> closingBalance,
  Value<Money> totalSales,
  Value<String> status,
  Value<String?> date,
  Value<Money> totalReturns,
  Value<Money> totalExpenses,
  Value<Money> expectedCash,
  Value<Money?> actualCash,
  Value<String?> syncedAt,
  Value<int> rev,
  Value<int> rowid,
});

class $$ShiftsTableFilterComposer
    extends Composer<_$PharmacyDatabase, $ShiftsTable> {
  $$ShiftsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get shiftNumber => $composableBuilder(
      column: $table.shiftNumber, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get cashierName => $composableBuilder(
      column: $table.cashierName, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get startTime => $composableBuilder(
      column: $table.startTime, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get endTime => $composableBuilder(
      column: $table.endTime, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<Money, Money, int> get openingBalance =>
      $composableBuilder(
          column: $table.openingBalance,
          builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<Money?, Money, int> get closingBalance =>
      $composableBuilder(
          column: $table.closingBalance,
          builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<Money, Money, int> get totalSales =>
      $composableBuilder(
          column: $table.totalSales,
          builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<String> get status => $composableBuilder(
      column: $table.status, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get date => $composableBuilder(
      column: $table.date, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<Money, Money, int> get totalReturns =>
      $composableBuilder(
          column: $table.totalReturns,
          builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<Money, Money, int> get totalExpenses =>
      $composableBuilder(
          column: $table.totalExpenses,
          builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<Money, Money, int> get expectedCash =>
      $composableBuilder(
          column: $table.expectedCash,
          builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnWithTypeConverterFilters<Money?, Money, int> get actualCash =>
      $composableBuilder(
          column: $table.actualCash,
          builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<String> get syncedAt => $composableBuilder(
      column: $table.syncedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get rev => $composableBuilder(
      column: $table.rev, builder: (column) => ColumnFilters(column));
}

class $$ShiftsTableOrderingComposer
    extends Composer<_$PharmacyDatabase, $ShiftsTable> {
  $$ShiftsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get shiftNumber => $composableBuilder(
      column: $table.shiftNumber, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get cashierName => $composableBuilder(
      column: $table.cashierName, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get startTime => $composableBuilder(
      column: $table.startTime, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get endTime => $composableBuilder(
      column: $table.endTime, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get openingBalance => $composableBuilder(
      column: $table.openingBalance,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get closingBalance => $composableBuilder(
      column: $table.closingBalance,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get totalSales => $composableBuilder(
      column: $table.totalSales, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get status => $composableBuilder(
      column: $table.status, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get date => $composableBuilder(
      column: $table.date, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get totalReturns => $composableBuilder(
      column: $table.totalReturns,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get totalExpenses => $composableBuilder(
      column: $table.totalExpenses,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get expectedCash => $composableBuilder(
      column: $table.expectedCash,
      builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get actualCash => $composableBuilder(
      column: $table.actualCash, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get syncedAt => $composableBuilder(
      column: $table.syncedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get rev => $composableBuilder(
      column: $table.rev, builder: (column) => ColumnOrderings(column));
}

class $$ShiftsTableAnnotationComposer
    extends Composer<_$PharmacyDatabase, $ShiftsTable> {
  $$ShiftsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get shiftNumber => $composableBuilder(
      column: $table.shiftNumber, builder: (column) => column);

  GeneratedColumn<String> get cashierName => $composableBuilder(
      column: $table.cashierName, builder: (column) => column);

  GeneratedColumn<String> get startTime =>
      $composableBuilder(column: $table.startTime, builder: (column) => column);

  GeneratedColumn<String> get endTime =>
      $composableBuilder(column: $table.endTime, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Money, int> get openingBalance =>
      $composableBuilder(
          column: $table.openingBalance, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Money?, int> get closingBalance =>
      $composableBuilder(
          column: $table.closingBalance, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Money, int> get totalSales =>
      $composableBuilder(
          column: $table.totalSales, builder: (column) => column);

  GeneratedColumn<String> get status =>
      $composableBuilder(column: $table.status, builder: (column) => column);

  GeneratedColumn<String> get date =>
      $composableBuilder(column: $table.date, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Money, int> get totalReturns =>
      $composableBuilder(
          column: $table.totalReturns, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Money, int> get totalExpenses =>
      $composableBuilder(
          column: $table.totalExpenses, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Money, int> get expectedCash =>
      $composableBuilder(
          column: $table.expectedCash, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Money?, int> get actualCash =>
      $composableBuilder(
          column: $table.actualCash, builder: (column) => column);

  GeneratedColumn<String> get syncedAt =>
      $composableBuilder(column: $table.syncedAt, builder: (column) => column);

  GeneratedColumn<int> get rev =>
      $composableBuilder(column: $table.rev, builder: (column) => column);
}

class $$ShiftsTableTableManager extends RootTableManager<
    _$PharmacyDatabase,
    $ShiftsTable,
    ShiftRow,
    $$ShiftsTableFilterComposer,
    $$ShiftsTableOrderingComposer,
    $$ShiftsTableAnnotationComposer,
    $$ShiftsTableCreateCompanionBuilder,
    $$ShiftsTableUpdateCompanionBuilder,
    (ShiftRow, BaseReferences<_$PharmacyDatabase, $ShiftsTable, ShiftRow>),
    ShiftRow,
    PrefetchHooks Function()> {
  $$ShiftsTableTableManager(_$PharmacyDatabase db, $ShiftsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ShiftsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ShiftsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ShiftsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<int> shiftNumber = const Value.absent(),
            Value<String?> cashierName = const Value.absent(),
            Value<String?> startTime = const Value.absent(),
            Value<String?> endTime = const Value.absent(),
            Value<Money> openingBalance = const Value.absent(),
            Value<Money?> closingBalance = const Value.absent(),
            Value<Money> totalSales = const Value.absent(),
            Value<String> status = const Value.absent(),
            Value<String?> date = const Value.absent(),
            Value<Money> totalReturns = const Value.absent(),
            Value<Money> totalExpenses = const Value.absent(),
            Value<Money> expectedCash = const Value.absent(),
            Value<Money?> actualCash = const Value.absent(),
            Value<String?> syncedAt = const Value.absent(),
            Value<int> rev = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              ShiftsCompanion(
            id: id,
            shiftNumber: shiftNumber,
            cashierName: cashierName,
            startTime: startTime,
            endTime: endTime,
            openingBalance: openingBalance,
            closingBalance: closingBalance,
            totalSales: totalSales,
            status: status,
            date: date,
            totalReturns: totalReturns,
            totalExpenses: totalExpenses,
            expectedCash: expectedCash,
            actualCash: actualCash,
            syncedAt: syncedAt,
            rev: rev,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required int shiftNumber,
            Value<String?> cashierName = const Value.absent(),
            Value<String?> startTime = const Value.absent(),
            Value<String?> endTime = const Value.absent(),
            Value<Money> openingBalance = const Value.absent(),
            Value<Money?> closingBalance = const Value.absent(),
            Value<Money> totalSales = const Value.absent(),
            Value<String> status = const Value.absent(),
            Value<String?> date = const Value.absent(),
            Value<Money> totalReturns = const Value.absent(),
            Value<Money> totalExpenses = const Value.absent(),
            Value<Money> expectedCash = const Value.absent(),
            Value<Money?> actualCash = const Value.absent(),
            Value<String?> syncedAt = const Value.absent(),
            Value<int> rev = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              ShiftsCompanion.insert(
            id: id,
            shiftNumber: shiftNumber,
            cashierName: cashierName,
            startTime: startTime,
            endTime: endTime,
            openingBalance: openingBalance,
            closingBalance: closingBalance,
            totalSales: totalSales,
            status: status,
            date: date,
            totalReturns: totalReturns,
            totalExpenses: totalExpenses,
            expectedCash: expectedCash,
            actualCash: actualCash,
            syncedAt: syncedAt,
            rev: rev,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$ShiftsTableProcessedTableManager = ProcessedTableManager<
    _$PharmacyDatabase,
    $ShiftsTable,
    ShiftRow,
    $$ShiftsTableFilterComposer,
    $$ShiftsTableOrderingComposer,
    $$ShiftsTableAnnotationComposer,
    $$ShiftsTableCreateCompanionBuilder,
    $$ShiftsTableUpdateCompanionBuilder,
    (ShiftRow, BaseReferences<_$PharmacyDatabase, $ShiftsTable, ShiftRow>),
    ShiftRow,
    PrefetchHooks Function()>;
typedef $$StockMovementsTableCreateCompanionBuilder = StockMovementsCompanion
    Function({
  required String id,
  required int itemId,
  required String refType,
  required String refId,
  Value<int> packsDelta,
  Value<int> unitsDelta,
  required String at,
  Value<String> reason,
  Value<int> rowid,
});
typedef $$StockMovementsTableUpdateCompanionBuilder = StockMovementsCompanion
    Function({
  Value<String> id,
  Value<int> itemId,
  Value<String> refType,
  Value<String> refId,
  Value<int> packsDelta,
  Value<int> unitsDelta,
  Value<String> at,
  Value<String> reason,
  Value<int> rowid,
});

class $$StockMovementsTableFilterComposer
    extends Composer<_$PharmacyDatabase, $StockMovementsTable> {
  $$StockMovementsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get itemId => $composableBuilder(
      column: $table.itemId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get refType => $composableBuilder(
      column: $table.refType, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get refId => $composableBuilder(
      column: $table.refId, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get packsDelta => $composableBuilder(
      column: $table.packsDelta, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get unitsDelta => $composableBuilder(
      column: $table.unitsDelta, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get at => $composableBuilder(
      column: $table.at, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get reason => $composableBuilder(
      column: $table.reason, builder: (column) => ColumnFilters(column));
}

class $$StockMovementsTableOrderingComposer
    extends Composer<_$PharmacyDatabase, $StockMovementsTable> {
  $$StockMovementsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get itemId => $composableBuilder(
      column: $table.itemId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get refType => $composableBuilder(
      column: $table.refType, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get refId => $composableBuilder(
      column: $table.refId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get packsDelta => $composableBuilder(
      column: $table.packsDelta, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get unitsDelta => $composableBuilder(
      column: $table.unitsDelta, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get at => $composableBuilder(
      column: $table.at, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get reason => $composableBuilder(
      column: $table.reason, builder: (column) => ColumnOrderings(column));
}

class $$StockMovementsTableAnnotationComposer
    extends Composer<_$PharmacyDatabase, $StockMovementsTable> {
  $$StockMovementsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<int> get itemId =>
      $composableBuilder(column: $table.itemId, builder: (column) => column);

  GeneratedColumn<String> get refType =>
      $composableBuilder(column: $table.refType, builder: (column) => column);

  GeneratedColumn<String> get refId =>
      $composableBuilder(column: $table.refId, builder: (column) => column);

  GeneratedColumn<int> get packsDelta => $composableBuilder(
      column: $table.packsDelta, builder: (column) => column);

  GeneratedColumn<int> get unitsDelta => $composableBuilder(
      column: $table.unitsDelta, builder: (column) => column);

  GeneratedColumn<String> get at =>
      $composableBuilder(column: $table.at, builder: (column) => column);

  GeneratedColumn<String> get reason =>
      $composableBuilder(column: $table.reason, builder: (column) => column);
}

class $$StockMovementsTableTableManager extends RootTableManager<
    _$PharmacyDatabase,
    $StockMovementsTable,
    StockMovement,
    $$StockMovementsTableFilterComposer,
    $$StockMovementsTableOrderingComposer,
    $$StockMovementsTableAnnotationComposer,
    $$StockMovementsTableCreateCompanionBuilder,
    $$StockMovementsTableUpdateCompanionBuilder,
    (
      StockMovement,
      BaseReferences<_$PharmacyDatabase, $StockMovementsTable, StockMovement>
    ),
    StockMovement,
    PrefetchHooks Function()> {
  $$StockMovementsTableTableManager(
      _$PharmacyDatabase db, $StockMovementsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$StockMovementsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$StockMovementsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$StockMovementsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<int> itemId = const Value.absent(),
            Value<String> refType = const Value.absent(),
            Value<String> refId = const Value.absent(),
            Value<int> packsDelta = const Value.absent(),
            Value<int> unitsDelta = const Value.absent(),
            Value<String> at = const Value.absent(),
            Value<String> reason = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              StockMovementsCompanion(
            id: id,
            itemId: itemId,
            refType: refType,
            refId: refId,
            packsDelta: packsDelta,
            unitsDelta: unitsDelta,
            at: at,
            reason: reason,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required int itemId,
            required String refType,
            required String refId,
            Value<int> packsDelta = const Value.absent(),
            Value<int> unitsDelta = const Value.absent(),
            required String at,
            Value<String> reason = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              StockMovementsCompanion.insert(
            id: id,
            itemId: itemId,
            refType: refType,
            refId: refId,
            packsDelta: packsDelta,
            unitsDelta: unitsDelta,
            at: at,
            reason: reason,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$StockMovementsTableProcessedTableManager = ProcessedTableManager<
    _$PharmacyDatabase,
    $StockMovementsTable,
    StockMovement,
    $$StockMovementsTableFilterComposer,
    $$StockMovementsTableOrderingComposer,
    $$StockMovementsTableAnnotationComposer,
    $$StockMovementsTableCreateCompanionBuilder,
    $$StockMovementsTableUpdateCompanionBuilder,
    (
      StockMovement,
      BaseReferences<_$PharmacyDatabase, $StockMovementsTable, StockMovement>
    ),
    StockMovement,
    PrefetchHooks Function()>;
typedef $$ExpensesTableCreateCompanionBuilder = ExpensesCompanion Function({
  required String id,
  Value<String?> date,
  Value<String?> time,
  Value<String> kind,
  required Money amount,
  Value<String?> note,
  Value<String?> createdAt,
  Value<String?> syncedAt,
  Value<int> rev,
  Value<int> rowid,
});
typedef $$ExpensesTableUpdateCompanionBuilder = ExpensesCompanion Function({
  Value<String> id,
  Value<String?> date,
  Value<String?> time,
  Value<String> kind,
  Value<Money> amount,
  Value<String?> note,
  Value<String?> createdAt,
  Value<String?> syncedAt,
  Value<int> rev,
  Value<int> rowid,
});

class $$ExpensesTableFilterComposer
    extends Composer<_$PharmacyDatabase, $ExpensesTable> {
  $$ExpensesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get date => $composableBuilder(
      column: $table.date, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get time => $composableBuilder(
      column: $table.time, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get kind => $composableBuilder(
      column: $table.kind, builder: (column) => ColumnFilters(column));

  ColumnWithTypeConverterFilters<Money, Money, int> get amount =>
      $composableBuilder(
          column: $table.amount,
          builder: (column) => ColumnWithTypeConverterFilters(column));

  ColumnFilters<String> get note => $composableBuilder(
      column: $table.note, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get syncedAt => $composableBuilder(
      column: $table.syncedAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get rev => $composableBuilder(
      column: $table.rev, builder: (column) => ColumnFilters(column));
}

class $$ExpensesTableOrderingComposer
    extends Composer<_$PharmacyDatabase, $ExpensesTable> {
  $$ExpensesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get date => $composableBuilder(
      column: $table.date, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get time => $composableBuilder(
      column: $table.time, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get kind => $composableBuilder(
      column: $table.kind, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get amount => $composableBuilder(
      column: $table.amount, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get note => $composableBuilder(
      column: $table.note, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get syncedAt => $composableBuilder(
      column: $table.syncedAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get rev => $composableBuilder(
      column: $table.rev, builder: (column) => ColumnOrderings(column));
}

class $$ExpensesTableAnnotationComposer
    extends Composer<_$PharmacyDatabase, $ExpensesTable> {
  $$ExpensesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get date =>
      $composableBuilder(column: $table.date, builder: (column) => column);

  GeneratedColumn<String> get time =>
      $composableBuilder(column: $table.time, builder: (column) => column);

  GeneratedColumn<String> get kind =>
      $composableBuilder(column: $table.kind, builder: (column) => column);

  GeneratedColumnWithTypeConverter<Money, int> get amount =>
      $composableBuilder(column: $table.amount, builder: (column) => column);

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<String> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<String> get syncedAt =>
      $composableBuilder(column: $table.syncedAt, builder: (column) => column);

  GeneratedColumn<int> get rev =>
      $composableBuilder(column: $table.rev, builder: (column) => column);
}

class $$ExpensesTableTableManager extends RootTableManager<
    _$PharmacyDatabase,
    $ExpensesTable,
    StockMovementRow,
    $$ExpensesTableFilterComposer,
    $$ExpensesTableOrderingComposer,
    $$ExpensesTableAnnotationComposer,
    $$ExpensesTableCreateCompanionBuilder,
    $$ExpensesTableUpdateCompanionBuilder,
    (
      StockMovementRow,
      BaseReferences<_$PharmacyDatabase, $ExpensesTable, StockMovementRow>
    ),
    StockMovementRow,
    PrefetchHooks Function()> {
  $$ExpensesTableTableManager(_$PharmacyDatabase db, $ExpensesTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ExpensesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ExpensesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ExpensesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String?> date = const Value.absent(),
            Value<String?> time = const Value.absent(),
            Value<String> kind = const Value.absent(),
            Value<Money> amount = const Value.absent(),
            Value<String?> note = const Value.absent(),
            Value<String?> createdAt = const Value.absent(),
            Value<String?> syncedAt = const Value.absent(),
            Value<int> rev = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              ExpensesCompanion(
            id: id,
            date: date,
            time: time,
            kind: kind,
            amount: amount,
            note: note,
            createdAt: createdAt,
            syncedAt: syncedAt,
            rev: rev,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            Value<String?> date = const Value.absent(),
            Value<String?> time = const Value.absent(),
            Value<String> kind = const Value.absent(),
            required Money amount,
            Value<String?> note = const Value.absent(),
            Value<String?> createdAt = const Value.absent(),
            Value<String?> syncedAt = const Value.absent(),
            Value<int> rev = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              ExpensesCompanion.insert(
            id: id,
            date: date,
            time: time,
            kind: kind,
            amount: amount,
            note: note,
            createdAt: createdAt,
            syncedAt: syncedAt,
            rev: rev,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$ExpensesTableProcessedTableManager = ProcessedTableManager<
    _$PharmacyDatabase,
    $ExpensesTable,
    StockMovementRow,
    $$ExpensesTableFilterComposer,
    $$ExpensesTableOrderingComposer,
    $$ExpensesTableAnnotationComposer,
    $$ExpensesTableCreateCompanionBuilder,
    $$ExpensesTableUpdateCompanionBuilder,
    (
      StockMovementRow,
      BaseReferences<_$PharmacyDatabase, $ExpensesTable, StockMovementRow>
    ),
    StockMovementRow,
    PrefetchHooks Function()>;
typedef $$SyncOutboxTableCreateCompanionBuilder = SyncOutboxCompanion Function({
  Value<int> id,
  required String entity,
  required String entityId,
  required String action,
  required String payload,
  required String createdAt,
  Value<int> attempts,
  Value<String?> lastError,
  Value<int> rev,
});
typedef $$SyncOutboxTableUpdateCompanionBuilder = SyncOutboxCompanion Function({
  Value<int> id,
  Value<String> entity,
  Value<String> entityId,
  Value<String> action,
  Value<String> payload,
  Value<String> createdAt,
  Value<int> attempts,
  Value<String?> lastError,
  Value<int> rev,
});

class $$SyncOutboxTableFilterComposer
    extends Composer<_$PharmacyDatabase, $SyncOutboxTable> {
  $$SyncOutboxTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get entity => $composableBuilder(
      column: $table.entity, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get entityId => $composableBuilder(
      column: $table.entityId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get action => $composableBuilder(
      column: $table.action, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get payload => $composableBuilder(
      column: $table.payload, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get attempts => $composableBuilder(
      column: $table.attempts, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get lastError => $composableBuilder(
      column: $table.lastError, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get rev => $composableBuilder(
      column: $table.rev, builder: (column) => ColumnFilters(column));
}

class $$SyncOutboxTableOrderingComposer
    extends Composer<_$PharmacyDatabase, $SyncOutboxTable> {
  $$SyncOutboxTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get entity => $composableBuilder(
      column: $table.entity, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get entityId => $composableBuilder(
      column: $table.entityId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get action => $composableBuilder(
      column: $table.action, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get payload => $composableBuilder(
      column: $table.payload, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get attempts => $composableBuilder(
      column: $table.attempts, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get lastError => $composableBuilder(
      column: $table.lastError, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get rev => $composableBuilder(
      column: $table.rev, builder: (column) => ColumnOrderings(column));
}

class $$SyncOutboxTableAnnotationComposer
    extends Composer<_$PharmacyDatabase, $SyncOutboxTable> {
  $$SyncOutboxTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get entity =>
      $composableBuilder(column: $table.entity, builder: (column) => column);

  GeneratedColumn<String> get entityId =>
      $composableBuilder(column: $table.entityId, builder: (column) => column);

  GeneratedColumn<String> get action =>
      $composableBuilder(column: $table.action, builder: (column) => column);

  GeneratedColumn<String> get payload =>
      $composableBuilder(column: $table.payload, builder: (column) => column);

  GeneratedColumn<String> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get attempts =>
      $composableBuilder(column: $table.attempts, builder: (column) => column);

  GeneratedColumn<String> get lastError =>
      $composableBuilder(column: $table.lastError, builder: (column) => column);

  GeneratedColumn<int> get rev =>
      $composableBuilder(column: $table.rev, builder: (column) => column);
}

class $$SyncOutboxTableTableManager extends RootTableManager<
    _$PharmacyDatabase,
    $SyncOutboxTable,
    OutboxRow,
    $$SyncOutboxTableFilterComposer,
    $$SyncOutboxTableOrderingComposer,
    $$SyncOutboxTableAnnotationComposer,
    $$SyncOutboxTableCreateCompanionBuilder,
    $$SyncOutboxTableUpdateCompanionBuilder,
    (
      OutboxRow,
      BaseReferences<_$PharmacyDatabase, $SyncOutboxTable, OutboxRow>
    ),
    OutboxRow,
    PrefetchHooks Function()> {
  $$SyncOutboxTableTableManager(_$PharmacyDatabase db, $SyncOutboxTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SyncOutboxTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SyncOutboxTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SyncOutboxTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String> entity = const Value.absent(),
            Value<String> entityId = const Value.absent(),
            Value<String> action = const Value.absent(),
            Value<String> payload = const Value.absent(),
            Value<String> createdAt = const Value.absent(),
            Value<int> attempts = const Value.absent(),
            Value<String?> lastError = const Value.absent(),
            Value<int> rev = const Value.absent(),
          }) =>
              SyncOutboxCompanion(
            id: id,
            entity: entity,
            entityId: entityId,
            action: action,
            payload: payload,
            createdAt: createdAt,
            attempts: attempts,
            lastError: lastError,
            rev: rev,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required String entity,
            required String entityId,
            required String action,
            required String payload,
            required String createdAt,
            Value<int> attempts = const Value.absent(),
            Value<String?> lastError = const Value.absent(),
            Value<int> rev = const Value.absent(),
          }) =>
              SyncOutboxCompanion.insert(
            id: id,
            entity: entity,
            entityId: entityId,
            action: action,
            payload: payload,
            createdAt: createdAt,
            attempts: attempts,
            lastError: lastError,
            rev: rev,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$SyncOutboxTableProcessedTableManager = ProcessedTableManager<
    _$PharmacyDatabase,
    $SyncOutboxTable,
    OutboxRow,
    $$SyncOutboxTableFilterComposer,
    $$SyncOutboxTableOrderingComposer,
    $$SyncOutboxTableAnnotationComposer,
    $$SyncOutboxTableCreateCompanionBuilder,
    $$SyncOutboxTableUpdateCompanionBuilder,
    (
      OutboxRow,
      BaseReferences<_$PharmacyDatabase, $SyncOutboxTable, OutboxRow>
    ),
    OutboxRow,
    PrefetchHooks Function()>;
typedef $$SyncMetaTableCreateCompanionBuilder = SyncMetaCompanion Function({
  required String key,
  required String value,
  Value<int> rowid,
});
typedef $$SyncMetaTableUpdateCompanionBuilder = SyncMetaCompanion Function({
  Value<String> key,
  Value<String> value,
  Value<int> rowid,
});

class $$SyncMetaTableFilterComposer
    extends Composer<_$PharmacyDatabase, $SyncMetaTable> {
  $$SyncMetaTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key => $composableBuilder(
      column: $table.key, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get value => $composableBuilder(
      column: $table.value, builder: (column) => ColumnFilters(column));
}

class $$SyncMetaTableOrderingComposer
    extends Composer<_$PharmacyDatabase, $SyncMetaTable> {
  $$SyncMetaTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key => $composableBuilder(
      column: $table.key, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get value => $composableBuilder(
      column: $table.value, builder: (column) => ColumnOrderings(column));
}

class $$SyncMetaTableAnnotationComposer
    extends Composer<_$PharmacyDatabase, $SyncMetaTable> {
  $$SyncMetaTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);
}

class $$SyncMetaTableTableManager extends RootTableManager<
    _$PharmacyDatabase,
    $SyncMetaTable,
    SyncMetaRow,
    $$SyncMetaTableFilterComposer,
    $$SyncMetaTableOrderingComposer,
    $$SyncMetaTableAnnotationComposer,
    $$SyncMetaTableCreateCompanionBuilder,
    $$SyncMetaTableUpdateCompanionBuilder,
    (
      SyncMetaRow,
      BaseReferences<_$PharmacyDatabase, $SyncMetaTable, SyncMetaRow>
    ),
    SyncMetaRow,
    PrefetchHooks Function()> {
  $$SyncMetaTableTableManager(_$PharmacyDatabase db, $SyncMetaTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SyncMetaTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SyncMetaTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SyncMetaTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> key = const Value.absent(),
            Value<String> value = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              SyncMetaCompanion(
            key: key,
            value: value,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String key,
            required String value,
            Value<int> rowid = const Value.absent(),
          }) =>
              SyncMetaCompanion.insert(
            key: key,
            value: value,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$SyncMetaTableProcessedTableManager = ProcessedTableManager<
    _$PharmacyDatabase,
    $SyncMetaTable,
    SyncMetaRow,
    $$SyncMetaTableFilterComposer,
    $$SyncMetaTableOrderingComposer,
    $$SyncMetaTableAnnotationComposer,
    $$SyncMetaTableCreateCompanionBuilder,
    $$SyncMetaTableUpdateCompanionBuilder,
    (
      SyncMetaRow,
      BaseReferences<_$PharmacyDatabase, $SyncMetaTable, SyncMetaRow>
    ),
    SyncMetaRow,
    PrefetchHooks Function()>;
typedef $$CustomersTableCreateCompanionBuilder = CustomersCompanion Function({
  Value<int> id,
  required String name,
  Value<String> phone,
  Value<String?> note,
  Value<String> createdAt,
  Value<int> rev,
});
typedef $$CustomersTableUpdateCompanionBuilder = CustomersCompanion Function({
  Value<int> id,
  Value<String> name,
  Value<String> phone,
  Value<String?> note,
  Value<String> createdAt,
  Value<int> rev,
});

class $$CustomersTableFilterComposer
    extends Composer<_$PharmacyDatabase, $CustomersTable> {
  $$CustomersTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get phone => $composableBuilder(
      column: $table.phone, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get note => $composableBuilder(
      column: $table.note, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get rev => $composableBuilder(
      column: $table.rev, builder: (column) => ColumnFilters(column));
}

class $$CustomersTableOrderingComposer
    extends Composer<_$PharmacyDatabase, $CustomersTable> {
  $$CustomersTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<int> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get phone => $composableBuilder(
      column: $table.phone, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get note => $composableBuilder(
      column: $table.note, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get createdAt => $composableBuilder(
      column: $table.createdAt, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get rev => $composableBuilder(
      column: $table.rev, builder: (column) => ColumnOrderings(column));
}

class $$CustomersTableAnnotationComposer
    extends Composer<_$PharmacyDatabase, $CustomersTable> {
  $$CustomersTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<int> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<String> get phone =>
      $composableBuilder(column: $table.phone, builder: (column) => column);

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<String> get createdAt =>
      $composableBuilder(column: $table.createdAt, builder: (column) => column);

  GeneratedColumn<int> get rev =>
      $composableBuilder(column: $table.rev, builder: (column) => column);
}

class $$CustomersTableTableManager extends RootTableManager<
    _$PharmacyDatabase,
    $CustomersTable,
    CustomerRow,
    $$CustomersTableFilterComposer,
    $$CustomersTableOrderingComposer,
    $$CustomersTableAnnotationComposer,
    $$CustomersTableCreateCompanionBuilder,
    $$CustomersTableUpdateCompanionBuilder,
    (
      CustomerRow,
      BaseReferences<_$PharmacyDatabase, $CustomersTable, CustomerRow>
    ),
    CustomerRow,
    PrefetchHooks Function()> {
  $$CustomersTableTableManager(_$PharmacyDatabase db, $CustomersTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$CustomersTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$CustomersTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$CustomersTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<int> id = const Value.absent(),
            Value<String> name = const Value.absent(),
            Value<String> phone = const Value.absent(),
            Value<String?> note = const Value.absent(),
            Value<String> createdAt = const Value.absent(),
            Value<int> rev = const Value.absent(),
          }) =>
              CustomersCompanion(
            id: id,
            name: name,
            phone: phone,
            note: note,
            createdAt: createdAt,
            rev: rev,
          ),
          createCompanionCallback: ({
            Value<int> id = const Value.absent(),
            required String name,
            Value<String> phone = const Value.absent(),
            Value<String?> note = const Value.absent(),
            Value<String> createdAt = const Value.absent(),
            Value<int> rev = const Value.absent(),
          }) =>
              CustomersCompanion.insert(
            id: id,
            name: name,
            phone: phone,
            note: note,
            createdAt: createdAt,
            rev: rev,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$CustomersTableProcessedTableManager = ProcessedTableManager<
    _$PharmacyDatabase,
    $CustomersTable,
    CustomerRow,
    $$CustomersTableFilterComposer,
    $$CustomersTableOrderingComposer,
    $$CustomersTableAnnotationComposer,
    $$CustomersTableCreateCompanionBuilder,
    $$CustomersTableUpdateCompanionBuilder,
    (
      CustomerRow,
      BaseReferences<_$PharmacyDatabase, $CustomersTable, CustomerRow>
    ),
    CustomerRow,
    PrefetchHooks Function()>;
typedef $$ShortageNotesTableCreateCompanionBuilder = ShortageNotesCompanion
    Function({
  required String id,
  required String date,
  Value<String> time,
  required String name,
  Value<int?> itemId,
  Value<String> source,
  Value<int> quantity,
  Value<String?> note,
  Value<int> rev,
  Value<int> rowid,
});
typedef $$ShortageNotesTableUpdateCompanionBuilder = ShortageNotesCompanion
    Function({
  Value<String> id,
  Value<String> date,
  Value<String> time,
  Value<String> name,
  Value<int?> itemId,
  Value<String> source,
  Value<int> quantity,
  Value<String?> note,
  Value<int> rev,
  Value<int> rowid,
});

class $$ShortageNotesTableFilterComposer
    extends Composer<_$PharmacyDatabase, $ShortageNotesTable> {
  $$ShortageNotesTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get date => $composableBuilder(
      column: $table.date, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get time => $composableBuilder(
      column: $table.time, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get itemId => $composableBuilder(
      column: $table.itemId, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get source => $composableBuilder(
      column: $table.source, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get quantity => $composableBuilder(
      column: $table.quantity, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get note => $composableBuilder(
      column: $table.note, builder: (column) => ColumnFilters(column));

  ColumnFilters<int> get rev => $composableBuilder(
      column: $table.rev, builder: (column) => ColumnFilters(column));
}

class $$ShortageNotesTableOrderingComposer
    extends Composer<_$PharmacyDatabase, $ShortageNotesTable> {
  $$ShortageNotesTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get id => $composableBuilder(
      column: $table.id, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get date => $composableBuilder(
      column: $table.date, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get time => $composableBuilder(
      column: $table.time, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get name => $composableBuilder(
      column: $table.name, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get itemId => $composableBuilder(
      column: $table.itemId, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get source => $composableBuilder(
      column: $table.source, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get quantity => $composableBuilder(
      column: $table.quantity, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get note => $composableBuilder(
      column: $table.note, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<int> get rev => $composableBuilder(
      column: $table.rev, builder: (column) => ColumnOrderings(column));
}

class $$ShortageNotesTableAnnotationComposer
    extends Composer<_$PharmacyDatabase, $ShortageNotesTable> {
  $$ShortageNotesTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get id =>
      $composableBuilder(column: $table.id, builder: (column) => column);

  GeneratedColumn<String> get date =>
      $composableBuilder(column: $table.date, builder: (column) => column);

  GeneratedColumn<String> get time =>
      $composableBuilder(column: $table.time, builder: (column) => column);

  GeneratedColumn<String> get name =>
      $composableBuilder(column: $table.name, builder: (column) => column);

  GeneratedColumn<int> get itemId =>
      $composableBuilder(column: $table.itemId, builder: (column) => column);

  GeneratedColumn<String> get source =>
      $composableBuilder(column: $table.source, builder: (column) => column);

  GeneratedColumn<int> get quantity =>
      $composableBuilder(column: $table.quantity, builder: (column) => column);

  GeneratedColumn<String> get note =>
      $composableBuilder(column: $table.note, builder: (column) => column);

  GeneratedColumn<int> get rev =>
      $composableBuilder(column: $table.rev, builder: (column) => column);
}

class $$ShortageNotesTableTableManager extends RootTableManager<
    _$PharmacyDatabase,
    $ShortageNotesTable,
    ShortageNoteRow,
    $$ShortageNotesTableFilterComposer,
    $$ShortageNotesTableOrderingComposer,
    $$ShortageNotesTableAnnotationComposer,
    $$ShortageNotesTableCreateCompanionBuilder,
    $$ShortageNotesTableUpdateCompanionBuilder,
    (
      ShortageNoteRow,
      BaseReferences<_$PharmacyDatabase, $ShortageNotesTable, ShortageNoteRow>
    ),
    ShortageNoteRow,
    PrefetchHooks Function()> {
  $$ShortageNotesTableTableManager(
      _$PharmacyDatabase db, $ShortageNotesTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$ShortageNotesTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$ShortageNotesTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$ShortageNotesTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> id = const Value.absent(),
            Value<String> date = const Value.absent(),
            Value<String> time = const Value.absent(),
            Value<String> name = const Value.absent(),
            Value<int?> itemId = const Value.absent(),
            Value<String> source = const Value.absent(),
            Value<int> quantity = const Value.absent(),
            Value<String?> note = const Value.absent(),
            Value<int> rev = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              ShortageNotesCompanion(
            id: id,
            date: date,
            time: time,
            name: name,
            itemId: itemId,
            source: source,
            quantity: quantity,
            note: note,
            rev: rev,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String id,
            required String date,
            Value<String> time = const Value.absent(),
            required String name,
            Value<int?> itemId = const Value.absent(),
            Value<String> source = const Value.absent(),
            Value<int> quantity = const Value.absent(),
            Value<String?> note = const Value.absent(),
            Value<int> rev = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              ShortageNotesCompanion.insert(
            id: id,
            date: date,
            time: time,
            name: name,
            itemId: itemId,
            source: source,
            quantity: quantity,
            note: note,
            rev: rev,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$ShortageNotesTableProcessedTableManager = ProcessedTableManager<
    _$PharmacyDatabase,
    $ShortageNotesTable,
    ShortageNoteRow,
    $$ShortageNotesTableFilterComposer,
    $$ShortageNotesTableOrderingComposer,
    $$ShortageNotesTableAnnotationComposer,
    $$ShortageNotesTableCreateCompanionBuilder,
    $$ShortageNotesTableUpdateCompanionBuilder,
    (
      ShortageNoteRow,
      BaseReferences<_$PharmacyDatabase, $ShortageNotesTable, ShortageNoteRow>
    ),
    ShortageNoteRow,
    PrefetchHooks Function()>;
typedef $$SettingsTableCreateCompanionBuilder = SettingsCompanion Function({
  required String key,
  required String value,
  Value<int> rowid,
});
typedef $$SettingsTableUpdateCompanionBuilder = SettingsCompanion Function({
  Value<String> key,
  Value<String> value,
  Value<int> rowid,
});

class $$SettingsTableFilterComposer
    extends Composer<_$PharmacyDatabase, $SettingsTable> {
  $$SettingsTableFilterComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnFilters<String> get key => $composableBuilder(
      column: $table.key, builder: (column) => ColumnFilters(column));

  ColumnFilters<String> get value => $composableBuilder(
      column: $table.value, builder: (column) => ColumnFilters(column));
}

class $$SettingsTableOrderingComposer
    extends Composer<_$PharmacyDatabase, $SettingsTable> {
  $$SettingsTableOrderingComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  ColumnOrderings<String> get key => $composableBuilder(
      column: $table.key, builder: (column) => ColumnOrderings(column));

  ColumnOrderings<String> get value => $composableBuilder(
      column: $table.value, builder: (column) => ColumnOrderings(column));
}

class $$SettingsTableAnnotationComposer
    extends Composer<_$PharmacyDatabase, $SettingsTable> {
  $$SettingsTableAnnotationComposer({
    required super.$db,
    required super.$table,
    super.joinBuilder,
    super.$addJoinBuilderToRootComposer,
    super.$removeJoinBuilderFromRootComposer,
  });
  GeneratedColumn<String> get key =>
      $composableBuilder(column: $table.key, builder: (column) => column);

  GeneratedColumn<String> get value =>
      $composableBuilder(column: $table.value, builder: (column) => column);
}

class $$SettingsTableTableManager extends RootTableManager<
    _$PharmacyDatabase,
    $SettingsTable,
    SettingRow,
    $$SettingsTableFilterComposer,
    $$SettingsTableOrderingComposer,
    $$SettingsTableAnnotationComposer,
    $$SettingsTableCreateCompanionBuilder,
    $$SettingsTableUpdateCompanionBuilder,
    (
      SettingRow,
      BaseReferences<_$PharmacyDatabase, $SettingsTable, SettingRow>
    ),
    SettingRow,
    PrefetchHooks Function()> {
  $$SettingsTableTableManager(_$PharmacyDatabase db, $SettingsTable table)
      : super(TableManagerState(
          db: db,
          table: table,
          createFilteringComposer: () =>
              $$SettingsTableFilterComposer($db: db, $table: table),
          createOrderingComposer: () =>
              $$SettingsTableOrderingComposer($db: db, $table: table),
          createComputedFieldComposer: () =>
              $$SettingsTableAnnotationComposer($db: db, $table: table),
          updateCompanionCallback: ({
            Value<String> key = const Value.absent(),
            Value<String> value = const Value.absent(),
            Value<int> rowid = const Value.absent(),
          }) =>
              SettingsCompanion(
            key: key,
            value: value,
            rowid: rowid,
          ),
          createCompanionCallback: ({
            required String key,
            required String value,
            Value<int> rowid = const Value.absent(),
          }) =>
              SettingsCompanion.insert(
            key: key,
            value: value,
            rowid: rowid,
          ),
          withReferenceMapper: (p0) => p0
              .map((e) => (e.readTable(table), BaseReferences(db, table, e)))
              .toList(),
          prefetchHooksCallback: null,
        ));
}

typedef $$SettingsTableProcessedTableManager = ProcessedTableManager<
    _$PharmacyDatabase,
    $SettingsTable,
    SettingRow,
    $$SettingsTableFilterComposer,
    $$SettingsTableOrderingComposer,
    $$SettingsTableAnnotationComposer,
    $$SettingsTableCreateCompanionBuilder,
    $$SettingsTableUpdateCompanionBuilder,
    (
      SettingRow,
      BaseReferences<_$PharmacyDatabase, $SettingsTable, SettingRow>
    ),
    SettingRow,
    PrefetchHooks Function()>;

class $PharmacyDatabaseManager {
  final _$PharmacyDatabase _db;
  $PharmacyDatabaseManager(this._db);
  $$ItemsTableTableManager get items =>
      $$ItemsTableTableManager(_db, _db.items);
  $$VendorsTableTableManager get vendors =>
      $$VendorsTableTableManager(_db, _db.vendors);
  $$PosTicketsTableTableManager get posTickets =>
      $$PosTicketsTableTableManager(_db, _db.posTickets);
  $$PurchaseInvoicesTableTableManager get purchaseInvoices =>
      $$PurchaseInvoicesTableTableManager(_db, _db.purchaseInvoices);
  $$ShiftsTableTableManager get shifts =>
      $$ShiftsTableTableManager(_db, _db.shifts);
  $$StockMovementsTableTableManager get stockMovements =>
      $$StockMovementsTableTableManager(_db, _db.stockMovements);
  $$ExpensesTableTableManager get expenses =>
      $$ExpensesTableTableManager(_db, _db.expenses);
  $$SyncOutboxTableTableManager get syncOutbox =>
      $$SyncOutboxTableTableManager(_db, _db.syncOutbox);
  $$SyncMetaTableTableManager get syncMeta =>
      $$SyncMetaTableTableManager(_db, _db.syncMeta);
  $$CustomersTableTableManager get customers =>
      $$CustomersTableTableManager(_db, _db.customers);
  $$ShortageNotesTableTableManager get shortageNotes =>
      $$ShortageNotesTableTableManager(_db, _db.shortageNotes);
  $$SettingsTableTableManager get settings =>
      $$SettingsTableTableManager(_db, _db.settings);
}
