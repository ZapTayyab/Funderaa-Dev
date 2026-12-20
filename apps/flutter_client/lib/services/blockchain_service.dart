import 'package:http/http.dart' as http;
import 'package:web3dart/web3dart.dart';

import '../core/errors/error_handler.dart';

/// VentureLink Blockchain Service
/// Uses Ethereum Sepolia testnet for audit-trail writes.
class BlockchainService {
  BlockchainService._();

  static const String _rpcUrl = 'https://ethereum-sepolia-rpc.publicnode.com';
  static const String _contractAddress =
      '0xD7ACd2a9FD159E69Bb102A1ca21C9a3e3A5F771B';
  static const String _profitVaultAddress =
      '0xf8e81D47203A594245E36C48e151709F0C19fBe8';

  static const String _contractAbi = '''
[
  {
    "inputs": [
      {"internalType": "string", "name": "investmentId", "type": "string"},
      {"internalType": "string", "name": "investorId", "type": "string"},
      {"internalType": "string", "name": "startupId", "type": "string"},
      {"internalType": "string", "name": "roundId", "type": "string"},
      {"internalType": "uint256", "name": "amountUsd", "type": "uint256"}
    ],
    "name": "recordInvestment",
    "outputs": [],
    "stateMutability": "nonpayable",
    "type": "function"
  },
  {
    "inputs": [{"internalType": "string", "name": "investmentId", "type": "string"}],
    "name": "getInvestment",
    "outputs": [
      {"internalType": "string", "name": "investorId", "type": "string"},
      {"internalType": "string", "name": "startupId", "type": "string"},
      {"internalType": "string", "name": "roundId", "type": "string"},
      {"internalType": "uint256", "name": "amountUsd", "type": "uint256"},
      {"internalType": "uint256", "name": "timestamp", "type": "uint256"},
      {"internalType": "bool", "name": "exists", "type": "bool"}
    ],
    "stateMutability": "view",
    "type": "function"
  },
  {
    "anonymous": false,
    "inputs": [
      {"indexed": true, "internalType": "string", "name": "investmentId", "type": "string"},
      {"indexed": false, "internalType": "string", "name": "investorId", "type": "string"},
      {"indexed": false, "internalType": "string", "name": "startupId", "type": "string"},
      {"indexed": false, "internalType": "uint256", "name": "amountUsd", "type": "uint256"},
      {"indexed": false, "internalType": "uint256", "name": "timestamp", "type": "uint256"}
    ],
    "name": "InvestmentRecorded",
    "type": "event"
  }
]
''';

  static const String _profitVaultAbi = '''
[
  {
    "inputs": [
      {"internalType": "string", "name": "roundId", "type": "string"},
      {"internalType": "string", "name": "investorId", "type": "string"},
      {"internalType": "uint256", "name": "investmentAmountUsd", "type": "uint256"},
      {"internalType": "uint256", "name": "totalRoundAmountUsd", "type": "uint256"}
    ],
    "name": "recordOwnershipStake",
    "outputs": [],
    "stateMutability": "nonpayable",
    "type": "function"
  },
  {
    "inputs": [
      {"internalType": "string", "name": "distributionId", "type": "string"},
      {"internalType": "string", "name": "roundId", "type": "string"},
      {"internalType": "string", "name": "startupId", "type": "string"},
      {"internalType": "string", "name": "investorId", "type": "string"},
      {"internalType": "uint256", "name": "investmentAmountUsd", "type": "uint256"},
      {"internalType": "uint256", "name": "totalRoundValueUsd", "type": "uint256"},
      {"internalType": "uint256", "name": "ownershipPercent", "type": "uint256"},
      {"internalType": "uint256", "name": "profitAmountUsd", "type": "uint256"},
      {"internalType": "string", "name": "payoutMethod", "type": "string"},
      {"internalType": "string", "name": "payoutReference", "type": "string"}
    ],
    "name": "recordProfitDistribution",
    "outputs": [],
    "stateMutability": "nonpayable",
    "type": "function"
  },
  {
    "inputs": [{"internalType": "string", "name": "distributionId", "type": "string"}],
    "name": "getDistribution",
    "outputs": [
      {"internalType": "string", "name": "roundId", "type": "string"},
      {"internalType": "string", "name": "investorId", "type": "string"},
      {"internalType": "uint256", "name": "investmentAmountUsd", "type": "uint256"},
      {"internalType": "uint256", "name": "totalRoundValueUsd", "type": "uint256"},
      {"internalType": "uint256", "name": "ownershipPercent", "type": "uint256"},
      {"internalType": "uint256", "name": "profitAmountUsd", "type": "uint256"},
      {"internalType": "string", "name": "payoutMethod", "type": "string"},
      {"internalType": "string", "name": "payoutReference", "type": "string"},
      {"internalType": "uint256", "name": "distributedAt", "type": "uint256"},
      {"internalType": "bool", "name": "exists", "type": "bool"}
    ],
    "stateMutability": "view",
    "type": "function"
  },
  {
    "anonymous": false,
    "inputs": [
      {"indexed": true, "internalType": "string", "name": "distributionId", "type": "string"},
      {"indexed": false, "internalType": "string", "name": "roundId", "type": "string"},
      {"indexed": false, "internalType": "string", "name": "investorId", "type": "string"},
      {"indexed": false, "internalType": "uint256", "name": "profitAmountUsd", "type": "uint256"},
      {"indexed": false, "internalType": "string", "name": "payoutReference", "type": "string"},
      {"indexed": false, "internalType": "uint256", "name": "timestamp", "type": "uint256"}
    ],
    "name": "ProfitDistributionRecorded",
    "type": "event"
  },
  {
    "anonymous": false,
    "inputs": [
      {"indexed": true, "internalType": "string", "name": "roundId", "type": "string"},
      {"indexed": true, "internalType": "string", "name": "investorId", "type": "string"},
      {"indexed": false, "internalType": "uint256", "name": "investmentAmountUsd", "type": "uint256"},
      {"indexed": false, "internalType": "uint256", "name": "ownershipPercent", "type": "uint256"}
    ],
    "name": "OwnershipStakeRecorded",
    "type": "event"
  }
]
''';

  static Web3Client? _client;
  static DeployedContract? _contract;
  static DeployedContract? _profitVaultContract;
  static EthPrivateKey? _credentials;

  static Future<void> init({required String privateKey}) async {
    _client = Web3Client(_rpcUrl, http.Client());

    if (privateKey.isNotEmpty) {
      _credentials = EthPrivateKey.fromHex(privateKey);
    } else {
      ErrorHandler.log(
          'BlockchainService: No private key provided. Blockchain writes will use mock receipts.');
    }

    final investmentAbi =
        ContractAbi.fromJson(_contractAbi, 'InvestmentLedger');
    _contract = DeployedContract(
      investmentAbi,
      EthereumAddress.fromHex(_contractAddress),
    );

    final profitAbi = ContractAbi.fromJson(_profitVaultAbi, 'ProfitVault');
    _profitVaultContract = DeployedContract(
      profitAbi,
      EthereumAddress.fromHex(_profitVaultAddress),
    );

    ErrorHandler.log('BlockchainService initialized on Sepolia testnet');
  }

  static Future<void> _ensureClient() async {
    _client ??= Web3Client(_rpcUrl, http.Client());
    _contract ??= DeployedContract(
      ContractAbi.fromJson(_contractAbi, 'InvestmentLedger'),
      EthereumAddress.fromHex(_contractAddress),
    );
    _profitVaultContract ??= DeployedContract(
      ContractAbi.fromJson(_profitVaultAbi, 'ProfitVault'),
      EthereumAddress.fromHex(_profitVaultAddress),
    );
  }

  static Future<BlockchainReceipt> recordInvestment({
    required String investmentId,
    required String investorId,
    required String startupId,
    required String roundId,
    required double amountUsd,
  }) async {
    if (_client == null ||
        _contract == null ||
        _contractAddress == '0x0000000000000000000000000000000000000000') {
      return _mockReceipt(investmentId, amountUsd);
    }

    try {
      final function = _contract!.function('recordInvestment');
      final amountInCents = BigInt.from((amountUsd * 100).round());
      final txHash = await _client!.sendTransaction(
        _credentials!,
        Transaction.callContract(
          contract: _contract!,
          function: function,
          parameters: [
            investmentId,
            investorId,
            startupId,
            roundId,
            amountInCents,
          ],
        ),
        chainId: 11155111,
        fetchChainIdFromNetworkId: false,
      );

      ErrorHandler.log('Investment recorded on blockchain: $txHash');
      return BlockchainReceipt(
        txHash: txHash,
        investmentId: investmentId,
        amountUsd: amountUsd,
        timestamp: DateTime.now(),
        network: 'Sepolia Testnet',
        explorerUrl: 'https://sepolia.etherscan.io/tx/$txHash',
        isMock: false,
      );
    } catch (e, stack) {
      ErrorHandler.log('Blockchain record failed, using mock',
          error: e, stackTrace: stack);
      return _mockReceipt(investmentId, amountUsd);
    }
  }

  static Future<bool> verifyInvestment(String investmentId) async {
    if (_client == null || _contract == null) return false;
    try {
      final function = _contract!.function('getInvestment');
      final result = await _client!.call(
        contract: _contract!,
        function: function,
        params: [investmentId],
      );
      return result[5] as bool;
    } catch (_) {
      return false;
    }
  }

  static Future<void> recordOwnershipStake({
    required String roundId,
    required String investorId,
    required int investmentAmountCents,
    required int totalRoundAmountCents,
  }) async {
    await _ensureClient();
    if (_credentials == null) {
      ErrorHandler.log(
          'BlockchainService: Skipping ownership stake (no private key)');
      return;
    }

    try {
      final function = _profitVaultContract!.function('recordOwnershipStake');
      await _client!.sendTransaction(
        _credentials!,
        Transaction.callContract(
          contract: _profitVaultContract!,
          function: function,
          parameters: [
            roundId,
            investorId,
            BigInt.from(investmentAmountCents),
            BigInt.from(totalRoundAmountCents),
          ],
        ),
        chainId: 11155111,
        fetchChainIdFromNetworkId: false,
      );
    } catch (e, stack) {
      ErrorHandler.log('Ownership stake recording failed',
          error: e, stackTrace: stack);
    }
  }

  static Future<BlockchainReceipt> recordProfitDistribution({
    required String distributionId,
    required String roundId,
    required String startupId,
    required String investorId,
    required int investmentAmountCents,
    required int totalRoundValueCents,
    required int ownershipBasisPoints,
    required int profitAmountCents,
    required String payoutMethod,
    required String payoutReference,
  }) async {
    await _ensureClient();
    if (_credentials == null) {
      ErrorHandler.log(
          'BlockchainService: No private key — returning mock receipt for distribution');
      return _mockReceipt(distributionId, profitAmountCents / 100.0);
    }

    try {
      final function =
          _profitVaultContract!.function('recordProfitDistribution');
      final txHash = await _client!.sendTransaction(
        _credentials!,
        Transaction.callContract(
          contract: _profitVaultContract!,
          function: function,
          parameters: [
            distributionId,
            roundId,
            startupId,
            investorId,
            BigInt.from(investmentAmountCents),
            BigInt.from(totalRoundValueCents),
            BigInt.from(ownershipBasisPoints),
            BigInt.from(profitAmountCents),
            payoutMethod,
            payoutReference,
          ],
        ),
        chainId: 11155111,
        fetchChainIdFromNetworkId: false,
      );

      return BlockchainReceipt(
        txHash: txHash,
        investmentId: distributionId,
        amountUsd: profitAmountCents / 100.0,
        timestamp: DateTime.now(),
        network: 'Sepolia Testnet',
        explorerUrl: 'https://sepolia.etherscan.io/tx/$txHash',
        isMock: false,
      );
    } catch (e, stack) {
      ErrorHandler.log('Blockchain profit distribution failed, using mock',
          error: e, stackTrace: stack);
      return _mockReceipt(distributionId, profitAmountCents / 100.0);
    }
  }

  static BlockchainReceipt _mockReceipt(String investmentId, double amountUsd) {
    final mockHash =
        '0x${investmentId.hashCode.abs().toRadixString(16).padLeft(64, '0')}';
    return BlockchainReceipt(
      txHash: mockHash,
      investmentId: investmentId,
      amountUsd: amountUsd,
      timestamp: DateTime.now(),
      network: 'Demo (Deploy contract for real chain)',
      explorerUrl: 'https://sepolia.etherscan.io',
      isMock: true,
    );
  }

  static Future<BlockchainReceipt> depositProfit(
    String roundId,
    double amountEth,
    String privateKey,
  ) async {
    await _ensureClient();

    if (privateKey.isEmpty) {
      return _mockReceipt(roundId, amountEth);
    }

    try {
      final credentials = EthPrivateKey.fromHex(privateKey);
      final amountWei = EtherAmount.inWei(BigInt.from((amountEth * 1e18).round()));
      final txHash = await _client!.sendTransaction(
        credentials,
        Transaction(
          to: EthereumAddress.fromHex(_profitVaultAddress),
          value: amountWei,
        ),
        chainId: 11155111,
        fetchChainIdFromNetworkId: false,
      );

      return BlockchainReceipt(
        txHash: txHash,
        investmentId: roundId,
        amountUsd: amountEth,
        timestamp: DateTime.now(),
        network: 'Sepolia Testnet',
        explorerUrl: 'https://sepolia.etherscan.io/tx/$txHash',
        isMock: false,
      );
    } catch (e, stack) {
      ErrorHandler.log('Profit deposit failed, using mock',
          error: e, stackTrace: stack);
      return _mockReceipt(roundId, amountEth);
    }
  }

  static Future<void> dispose() async {
    await _client?.dispose();
    _client = null;
    _contract = null;
    _profitVaultContract = null;
  }
}

class BlockchainReceipt {
  final String txHash;
  final String investmentId;
  final double amountUsd;
  final DateTime timestamp;
  final String network;
  final String explorerUrl;
  final bool isMock;

  const BlockchainReceipt({
    required this.txHash,
    required this.investmentId,
    required this.amountUsd,
    required this.timestamp,
    required this.network,
    required this.explorerUrl,
    required this.isMock,
  });

  factory BlockchainReceipt.mock(String investmentId) {
    final mockHash =
        '0x${investmentId.hashCode.abs().toRadixString(16).padLeft(64, '0')}';
    return BlockchainReceipt(
      txHash: mockHash,
      investmentId: investmentId,
      amountUsd: 0.0,
      timestamp: DateTime.now(),
      network: 'Demo (Deploy contract for real chain)',
      explorerUrl: 'https://sepolia.etherscan.io',
      isMock: true,
    );
  }

  String get shortHash =>
      '${txHash.substring(0, 10)}...${txHash.substring(txHash.length - 6)}';

  Map<String, dynamic> toMap() => {
        'txHash': txHash,
        'network': network,
        'explorerUrl': explorerUrl,
        'isMock': isMock,
        'recordedAt': timestamp.toIso8601String(),
      };
}
