import 'package:cloud_firestore/cloud_firestore.dart';
import '../enums/startup_status.dart';

class StartupModel {
  final String id;
  final String founderId;
  final String founderName;
  final String name;
  final String description;
  final String industry;
  final String? website;
  final String? location;
  final int teamSize;
  final String? logoUrl;
  final StartupStatus status;
  final String? rejectionReason;
  
  // NEW — Legal identity
  final String? businessRegNumber;
  final String? countryOfRegistration;
  final int? yearFounded;
  final String? businessType;
  
  // NEW — Founder verification
  final String? founderLegalName;
  final String? founderCNIC;
  final String? founderLinkedIn;
  final String? founderPhone;
  
  // NEW — Startup credibility
  final String? currentStage;
  final String? monthlyRevenue;
  final int? customerCount;
  final num? previousFunding;
  final int? teamFullTime;
  final int? teamPartTime;
  
  // NEW — Financial
  final num? targetAmount;
  final num? equityOffered;
  final Map<String, num>? useOfFunds;
  final String? projectedRevenue;
  final num? burnRate;
  
  // NEW — Documents
  final Map<String, String>? documents;
  final bool documentsVerified;
  
  // NEW — Special Category
  final bool isSpecialCategory;
  
  // NEW — Fraud detection
  final List<String> riskFlags;
  final int riskScore;
  final String? ipAddress;
  
  // NEW — Legal declarations
  final String? declarationSignature;
  final DateTime? declarationTimestamp;
  final String? declarationIpAddress;
  
  // NEW — Admin notes
  final String? adminNotes;
  final List<String>? conditionalRequirements;

  final String? _startupNumber;
  String get startupNumber => _startupNumber ?? 'FDR-000000';
  final num? valuation;
  final DateTime createdAt;
  final DateTime updatedAt;

  const StartupModel({
    required this.id,
    required this.founderId,
    required this.founderName,
    required this.name,
    required this.description,
    required this.industry,
    this.website,
    this.location,
    required this.teamSize,
    this.logoUrl,
    required this.status,
    this.rejectionReason,
    this.businessRegNumber,
    this.countryOfRegistration,
    this.yearFounded,
    this.businessType,
    this.founderLegalName,
    this.founderCNIC,
    this.founderLinkedIn,
    this.founderPhone,
    this.currentStage,
    this.monthlyRevenue,
    this.customerCount,
    this.previousFunding,
    this.teamFullTime,
    this.teamPartTime,
    this.targetAmount,
    this.equityOffered,
    this.useOfFunds,
    this.projectedRevenue,
    this.burnRate,
    this.documents,
    this.documentsVerified = false,
    this.isSpecialCategory = false,
    this.riskFlags = const [],
    this.riskScore = 0,
    this.ipAddress,
    this.declarationSignature,
    this.declarationTimestamp,
    this.declarationIpAddress,
    this.adminNotes,
    this.conditionalRequirements,
    String? startupNumber,
    this.valuation,
    required this.createdAt,
    required this.updatedAt,
  }) : _startupNumber = startupNumber;

  factory StartupModel.fromFirestore(DocumentSnapshot doc) {
    final data = doc.data() as Map<String, dynamic>;
    return StartupModel(
      id: doc.id,
      founderId: data['founderId'] as String? ?? '',
      founderName: data['founderName'] as String? ?? '',
      name: data['name'] as String? ?? '',
      description: data['description'] as String? ?? '',
      industry: data['industry'] as String? ?? '',
      website: data['website'] as String?,
      location: data['location'] as String?,
      teamSize: data['teamSize'] as int? ?? 1,
      logoUrl: data['logoUrl'] as String?,
      status: StartupStatus.fromString(data['status'] as String?),
      rejectionReason: data['rejectionReason'] as String?,
      businessRegNumber: data['businessRegNumber'] as String?,
      countryOfRegistration: data['countryOfRegistration'] as String?,
      yearFounded: data['yearFounded'] as int?,
      businessType: data['businessType'] as String?,
      founderLegalName: data['founderLegalName'] as String?,
      founderCNIC: data['founderCNIC'] as String?,
      founderLinkedIn: data['founderLinkedIn'] as String?,
      founderPhone: data['founderPhone'] as String?,
      currentStage: data['currentStage'] as String?,
      monthlyRevenue: data['monthlyRevenue'] as String?,
      customerCount: data['customerCount'] as int?,
      previousFunding: data['previousFunding'] as num?,
      teamFullTime: data['teamFullTime'] as int?,
      teamPartTime: data['teamPartTime'] as int?,
      targetAmount: data['targetAmount'] as num?,
      equityOffered: data['equityOffered'] as num?,
      useOfFunds: (data['useOfFunds'] as Map?)?.cast<String, num>(),
      projectedRevenue: data['projectedRevenue'] as String?,
      burnRate: data['burnRate'] as num?,
      documents: (data['documents'] as Map?)?.cast<String, String>(),
      documentsVerified: data['documentsVerified'] as bool? ?? false,
      isSpecialCategory: data['isSpecialCategory'] == true,
      riskFlags: (data['riskFlags'] as List?)?.cast<String>() ?? [],
      riskScore: data['riskScore'] as int? ?? 0,
      ipAddress: data['ipAddress'] as String?,
      declarationSignature: data['declarationSignature'] as String?,
      declarationTimestamp: (data['declarationTimestamp'] as Timestamp?)?.toDate(),
      declarationIpAddress: data['declarationIpAddress'] as String?,
      adminNotes: data['adminNotes'] as String?,
      conditionalRequirements: (data['conditionalRequirements'] as List?)?.cast<String>(),
      startupNumber: data['startupNumber'] as String? ?? 'FDR-000000',
      valuation: data['valuation'] as num?,
      createdAt: (data['createdAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
      updatedAt: (data['updatedAt'] as Timestamp?)?.toDate() ?? DateTime.now(),
    );
  }

  Map<String, dynamic> toFirestore() => {
        'founderId': founderId,
        'founderName': founderName,
        'name': name,
        'description': description,
        'industry': industry,
        'website': website,
        'location': location,
        'teamSize': teamSize,
        'logoUrl': logoUrl,
        'status': status.dbValue,
        'rejectionReason': rejectionReason,
        'businessRegNumber': businessRegNumber,
        'countryOfRegistration': countryOfRegistration,
        'yearFounded': yearFounded,
        'businessType': businessType,
        'founderLegalName': founderLegalName,
        'founderCNIC': founderCNIC,
        'founderLinkedIn': founderLinkedIn,
        'founderPhone': founderPhone,
        'currentStage': currentStage,
        'monthlyRevenue': monthlyRevenue,
        'customerCount': customerCount,
        'previousFunding': previousFunding,
        'teamFullTime': teamFullTime,
        'teamPartTime': teamPartTime,
        'targetAmount': targetAmount,
        'equityOffered': equityOffered,
        'useOfFunds': useOfFunds,
        'projectedRevenue': projectedRevenue,
        'burnRate': burnRate,
        'documents': documents,
        'documentsVerified': documentsVerified,
        'isSpecialCategory': isSpecialCategory,
        'riskFlags': riskFlags,
        'riskScore': riskScore,
        'ipAddress': ipAddress,
        'declarationSignature': declarationSignature,
        'declarationTimestamp': declarationTimestamp != null ? Timestamp.fromDate(declarationTimestamp!) : null,
        'declarationIpAddress': declarationIpAddress,
        'adminNotes': adminNotes,
        'conditionalRequirements': conditionalRequirements,
        'startupNumber': startupNumber,
        'valuation': valuation,
        'createdAt': Timestamp.fromDate(createdAt),
        'updatedAt': Timestamp.fromDate(updatedAt),
      };

  StartupModel copyWith({
    String? name,
    String? description,
    String? industry,
    String? website,
    String? location,
    int? teamSize,
    String? logoUrl,
    StartupStatus? status,
    String? rejectionReason,
    String? businessRegNumber,
    String? countryOfRegistration,
    int? yearFounded,
    String? businessType,
    String? founderLegalName,
    String? founderCNIC,
    String? founderLinkedIn,
    String? founderPhone,
    String? currentStage,
    String? monthlyRevenue,
    int? customerCount,
    num? previousFunding,
    int? teamFullTime,
    int? teamPartTime,
    num? targetAmount,
    num? equityOffered,
    Map<String, num>? useOfFunds,
    String? projectedRevenue,
    num? burnRate,
    Map<String, String>? documents,
    bool? documentsVerified,
    bool? isSpecialCategory,
    List<String>? riskFlags,
    int? riskScore,
    String? ipAddress,
    String? declarationSignature,
    DateTime? declarationTimestamp,
    String? declarationIpAddress,
    String? adminNotes,
    List<String>? conditionalRequirements,
    String? startupNumber,
    num? valuation,
  }) {
    return StartupModel(
      id: id,
      founderId: founderId,
      founderName: founderName,
      name: name ?? this.name,
      description: description ?? this.description,
      industry: industry ?? this.industry,
      website: website ?? this.website,
      location: location ?? this.location,
      teamSize: teamSize ?? this.teamSize,
      logoUrl: logoUrl ?? this.logoUrl,
      status: status ?? this.status,
      rejectionReason: rejectionReason ?? this.rejectionReason,
      businessRegNumber: businessRegNumber ?? this.businessRegNumber,
      countryOfRegistration: countryOfRegistration ?? this.countryOfRegistration,
      yearFounded: yearFounded ?? this.yearFounded,
      businessType: businessType ?? this.businessType,
      founderLegalName: founderLegalName ?? this.founderLegalName,
      founderCNIC: founderCNIC ?? this.founderCNIC,
      founderLinkedIn: founderLinkedIn ?? this.founderLinkedIn,
      founderPhone: founderPhone ?? this.founderPhone,
      currentStage: currentStage ?? this.currentStage,
      monthlyRevenue: monthlyRevenue ?? this.monthlyRevenue,
      customerCount: customerCount ?? this.customerCount,
      previousFunding: previousFunding ?? this.previousFunding,
      teamFullTime: teamFullTime ?? this.teamFullTime,
      teamPartTime: teamPartTime ?? this.teamPartTime,
      targetAmount: targetAmount ?? this.targetAmount,
      equityOffered: equityOffered ?? this.equityOffered,
      useOfFunds: useOfFunds ?? this.useOfFunds,
      projectedRevenue: projectedRevenue ?? this.projectedRevenue,
      burnRate: burnRate ?? this.burnRate,
      documents: documents ?? this.documents,
      documentsVerified: documentsVerified ?? this.documentsVerified,
      isSpecialCategory: isSpecialCategory ?? this.isSpecialCategory,
      riskFlags: riskFlags ?? this.riskFlags,
      riskScore: riskScore ?? this.riskScore,
      ipAddress: ipAddress ?? this.ipAddress,
      declarationSignature: declarationSignature ?? this.declarationSignature,
      declarationTimestamp: declarationTimestamp ?? this.declarationTimestamp,
      declarationIpAddress: declarationIpAddress ?? this.declarationIpAddress,
      adminNotes: adminNotes ?? this.adminNotes,
      conditionalRequirements: conditionalRequirements ?? this.conditionalRequirements,
      startupNumber: startupNumber ?? this.startupNumber,
      valuation: valuation ?? this.valuation,
      createdAt: createdAt,
      updatedAt: DateTime.now(),
    );
  }
}