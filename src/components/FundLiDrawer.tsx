import React, { useState } from 'react';
import { Send, Sparkles, X } from 'lucide-react';
import { useApp } from '../context/AppContext';
import { formatCurrency, SEPOLIA_CONTRACTS } from '../utils/calculators';
import { FundLiIcon } from './FundLiIcon';

interface Message {
  id: string;
  role: 'user' | 'assistant';
  content: string;
}

const SUGGESTIONS = [
  'Which funding rounds are open right now?',
  'How does the Sepolia audit trail work?',
  'How do profit distributions & claims work?',
  'What is required for KYC verification?',
];

export const FundLiDrawer: React.FC<{ open: boolean; onClose: () => void }> = ({
  open,
  onClose,
}) => {
  const { startups, rounds, investments, currentUser } = useApp();
  const [input, setInput] = useState('');
  const [messages, setMessages] = useState<Message[]>([]);

  if (!open) return null;

  const generateContextualReply = (query: string): string => {
    const q = query.toLowerCase();
    const openRounds = rounds.filter((r) => r.status === 'open');
    const approvedStartups = startups.filter((s) => s.status === 'approved');

    if (q.includes('open') || q.includes('round') || q.includes('invest')) {
      if (openRounds.length === 0) {
        return 'There are currently no open funding rounds. Check back soon or ask a founder to launch a new round.';
      }
      const list = openRounds
        .map(
          (r) =>
            `• ${r.startupName} (${r.title}): ${formatCurrency(r.raisedAmount)} raised of ${formatCurrency(r.targetAmount)} target (min ${formatCurrency(r.minInvestment)}).`,
        )
        .join('\n');
      return `Here are the live funding rounds on Funderaa right now:\n\n${list}\n\nYou can invest from the Funding Marketplace tab using Manual Escrow (Bank/EasyPaisa) or Card.`;
    }

    if (q.includes('sepolia') || q.includes('blockchain') || q.includes('contract') || q.includes('audit')) {
      return `Funderaa uses a dual-ledger model on Ethereum Sepolia:\n• InvestmentLedger (${SEPOLIA_CONTRACTS.investmentLedger}) records every verified investment receipt.\n• ProfitVault (${SEPOLIA_CONTRACTS.profitVault}) records investor ownership basis points and profit distribution proofs.\n\nNo real funds move on-chain — fiat transfers happen via Bank Transfer / EasyPaisa and are mirrored to Sepolia for tamper-proof auditability.`;
    }

    if (q.includes('profit') || q.includes('distribution') || q.includes('claim') || q.includes('withdraw')) {
      return `Profit Distribution follows a smooth 3-step flow:\n1. Admin selects a startup with available profits and clicks Release Profits, notifying investors via system alert, email, and dashboard pop-up.\n2. Investors add their payout account credentials and request a withdrawal.\n3. Admin verifies the credentials and releases the profit, changing the investor status to a green Released badge with a Sepolia proof hash.`;
    }

    if (q.includes('kyc') || q.includes('verif')) {
      return `To complete KYC verification, open Profile → Identity Verification and upload Front ID, Back ID, and a Selfie. Admins review submissions in the Moderation Queue.`;
    }

    return `Hi ${currentUser?.displayName.split(' ')[0] || 'there'}! Funderaa currently tracks ${approvedStartups.length} verified startups, ${openRounds.length} open funding rounds, and ${investments.length} ledger investments. Ask me about live rounds, Sepolia smart contracts, KYC, or profit payouts!`;
  };

  const handleSend = (textArg?: string) => {
    const text = (textArg ?? input).trim();
    if (!text) return;
    const userMsg: Message = { id: `u-${Date.now()}`, role: 'user', content: text };
    const replyMsg: Message = {
      id: `a-${Date.now() + 1}`,
      role: 'assistant',
      content: generateContextualReply(text),
    };
    setMessages((prev) => [...prev, userMsg, replyMsg]);
    if (!textArg) setInput('');
  };

  return (
    <div className="fixed inset-0 z-50 flex justify-end bg-black/45 backdrop-blur-xs">
      <div className="flex h-full w-full max-w-[420px] flex-col bg-[#F8FAFF] shadow-2xl">
        {/* Header */}
        <div className="flex items-center justify-between border-b border-[#E2E8F0] bg-[#0B1120] px-5 py-4 text-white">
          <div className="flex items-center gap-3">
            <div className="flex h-10 w-10 items-center justify-center">
              <FundLiIcon size={36} variant="dark" />
            </div>
            <div>
              <div className="flex items-center gap-1.5 text-sm font-bold">
                <span>FundLi Assistant</span>
                <Sparkles className="h-3.5 w-3.5 text-[#60A5FA]" />
              </div>
              <div className="text-[11px] text-[#94A3B8]">
                Contextual Startup &amp; Ledger Guide
              </div>
            </div>
          </div>
          <button
            type="button"
            onClick={onClose}
            className="rounded-lg p-1.5 text-[#94A3B8] transition hover:bg-white/10 hover:text-white"
          >
            <X className="h-5 w-5" />
          </button>
        </div>

        {/* Messages */}
        <div className="flex-1 space-y-4 overflow-y-auto p-5">
          {messages.length === 0 ? (
            <div className="flex flex-col items-center py-6 text-center">
              <div className="flex h-18 w-18 items-center justify-center">
                <FundLiIcon size={64} interactive detectionRadius={95} variant="light" />
              </div>
              <h3 className="mt-4 text-base font-bold text-[#0F172A]">
                How can FundLi help today?
              </h3>
              <p className="mt-1.5 max-w-[280px] text-xs leading-relaxed text-[#64748B]">
                Get instant answers on open funding rounds, Ethereum Sepolia receipts, KYC, or
                profit distributions.
              </p>
              <div className="mt-6 w-full space-y-2">
                {SUGGESTIONS.map((s) => (
                  <button
                    key={s}
                    type="button"
                    onClick={() => handleSend(s)}
                    className="w-full rounded-xl border border-[#E2E8F0] bg-white px-3.5 py-2.5 text-left text-xs font-medium text-[#334155] transition hover:border-[#1A73E8] hover:text-[#1A73E8]"
                  >
                    {s}
                  </button>
                ))}
              </div>
            </div>
          ) : (
            messages.map((m) => (
              <div
                key={m.id}
                className={`flex ${m.role === 'user' ? 'justify-end' : 'justify-start'}`}
              >
                <div
                  className={`max-w-[85%] rounded-2xl px-4 py-3 text-xs leading-relaxed whitespace-pre-line ${
                    m.role === 'user'
                      ? 'bg-[#1A73E8] text-white'
                      : 'border border-[#E2E8F0] bg-white text-[#0F172A] shadow-xs'
                  }`}
                >
                  {m.content}
                </div>
              </div>
            ))
          )}
        </div>

        {/* Input */}
        <form
          onSubmit={(e) => {
            e.preventDefault();
            handleSend();
          }}
          className="border-t border-[#E2E8F0] bg-white p-4"
        >
          <div className="flex items-center gap-2">
            <input
              type="text"
              value={input}
              onChange={(e) => setInput(e.target.value)}
              placeholder="Ask FundLi about rounds, Sepolia, or KYC..."
              className="flex-1 rounded-xl border border-[#E2E8F0] bg-[#F8FAFC] px-3.5 py-2.5 text-xs text-[#0F172A] placeholder-[#94A3B8] focus:border-[#1A73E8] focus:bg-white focus:outline-none"
            />
            <button
              type="submit"
              className="flex h-10 w-10 items-center justify-center rounded-xl bg-[#1A73E8] text-white transition hover:bg-[#1557B0]"
            >
              <Send className="h-4 w-4" />
            </button>
          </div>
        </form>
      </div>
    </div>
  );
};
