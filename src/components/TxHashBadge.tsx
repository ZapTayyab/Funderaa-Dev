import React, { useState } from 'react';
import { Check, Copy, ExternalLink, ShieldCheck } from 'lucide-react';

interface TxHashBadgeProps {
  txHash: string;
  label?: string;
  compact?: boolean;
}

export const TxHashBadge: React.FC<TxHashBadgeProps> = ({
  txHash,
  label = 'Blockchain Trx Hash (Sepolia)',
  compact = false,
}) => {
  const [copied, setCopied] = useState(false);

  const handleCopy = async (e: React.MouseEvent) => {
    e.stopPropagation();
    try {
      await navigator.clipboard.writeText(txHash);
      setCopied(true);
      setTimeout(() => setCopied(false), 1800);
    } catch {
      // Ignore clipboard errors in restricted frames
    }
  };

  if (compact) {
    return (
      <div className="flex items-center gap-2">
        <a
          href={`https://sepolia.etherscan.io/tx/${txHash}`}
          target="_blank"
          rel="noreferrer"
          onClick={(e) => e.stopPropagation()}
          className="font-mono-num inline-flex items-center gap-1 text-[11px] font-semibold text-[#1A73E8] hover:underline"
          title={txHash}
        >
          {txHash.slice(0, 10)}...{txHash.slice(-6)}
          <ExternalLink className="h-3 w-3" />
        </a>
        <button
          type="button"
          onClick={handleCopy}
          title="Copy transaction hash"
          className="rounded p-1 text-[#64748B] transition hover:bg-[#E2E8F0] hover:text-[#0F172A]"
        >
          {copied ? <Check className="h-3 w-3 text-[#16A34A]" /> : <Copy className="h-3 w-3" />}
        </button>
      </div>
    );
  }

  return (
    <div className="rounded-xl border border-[#DBEAFE] bg-[#EFF6FF]/70 p-3">
      <div className="flex items-center justify-between gap-2">
        <span className="inline-flex items-center gap-1.5 text-[11px] font-bold text-[#1E40AF]">
          <ShieldCheck className="h-3.5 w-3.5 text-[#1A73E8]" />
          {label}
        </span>
        <div className="flex items-center gap-1.5">
          <button
            type="button"
            onClick={handleCopy}
            className="inline-flex items-center gap-1 rounded-md border border-[#BFDBFE] bg-white px-2 py-0.5 text-[10px] font-bold text-[#1E40AF] transition hover:bg-[#DBEAFE]"
          >
            {copied ? (
              <>
                <Check className="h-3 w-3 text-[#16A34A]" />
                <span>Copied</span>
              </>
            ) : (
              <>
                <Copy className="h-3 w-3" />
                <span>Copy</span>
              </>
            )}
          </button>
          <a
            href={`https://sepolia.etherscan.io/tx/${txHash}`}
            target="_blank"
            rel="noreferrer"
            className="inline-flex items-center gap-1 rounded-md bg-[#1A73E8] px-2 py-0.5 text-[10px] font-bold text-white transition hover:bg-[#1557B0]"
          >
            <span>Etherscan</span>
            <ExternalLink className="h-2.5 w-2.5" />
          </a>
        </div>
      </div>
      <div className="font-mono-num mt-1.5 break-all text-[11px] font-medium text-[#1E293B]">
        {txHash}
      </div>
    </div>
  );
};
