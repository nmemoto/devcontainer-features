# プロジェクト概要

このプロジェクトは、セキュリティに特化した Dev Container Features を提供します。

## 主要機能

### firewall
- **目的**: 高度なネットワークセキュリティ制御
- **技術**: iptables + ipset による default-deny ファイアウォール
- **機能**: 
  - 自動DNS更新 (6時間毎)
  - IPv4/IPv6 デュアルスタック対応
  - 権限自動検出・セットアップ
  - セキュリティファースト設計

## アーキテクチャ

- **Build Phase**: パッケージインストール、設定ファイル作成
- **Runtime Phase**: iptables設定、ipset構築
- **Management**: `firewall` コマンドによる管理
- **Monitoring**: DNS refresh ログ、接続テスト

## Dev Container Features 仕様

Dev Container Features の仕様は [containers.dev](https://containers.dev/implementors/features/) を参照。

### 参考プロジェクト
- [feature-starter](https://github.com/devcontainers/feature-starter) - テンプレート
- [features](https://github.com/devcontainers/features) - 公式Features

## 開発ガイドライン

1. **セキュリティ優先**: default-deny、明示的許可設定
2. **堅牢性**: エラーハンドリング、権限チェック
3. **テスト**: 複数シナリオでの動作確認
4. **ドキュメント**: 設定例、トラブルシューティング
