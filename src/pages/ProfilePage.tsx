import React, { useState } from 'react';
import {
  Bell,
  CheckCircle2,
  LifeBuoy,
  Mail,
  RotateCcw,
  ShieldCheck,
  Upload,
  Wallet,
} from 'lucide-react';
import { useApp } from '../context/AppContext';
import { formatRelativeTime, isValidEthAddress } from '../utils/calculators';

export const ProfilePage: React.FC = () => {
  const {
    currentUser,
    tickets,
    notifications,
    updateProfile,
    submitKycVerification,
    createSupportTicket,
    markNotificationsRead,
    resetDemoData,
  } = useApp();

  const [displayName, setDisplayName] = useState(currentUser?.displayName ?? '');
  const [walletAddress, setWalletAddress] = useState(currentUser?.walletAddress ?? '');
  const [profileSaved, setProfileSaved] = useState<string | null>(null);

  // KYC state
  const [idType, setIdType] = useState('National ID Card');
  const [frontFile, setFrontFile] = useState('id_front_scan.jpg');
  const [backFile, setBackFile] = useState('id_back_scan.jpg');
  const [selfieFile, setSelfieFile] = useState('live_selfie.jpg');

  // Support state
  const [subject, setSubject] = useState('');
  const [message, setMessage] = useState('');
  const [ticketSent, setTicketSent] = useState(false);

  if (!currentUser) return null;

  const myTickets = tickets.filter((t) => t.userId === currentUser.uid);

  const handleSaveProfile = (e: React.FormEvent) => {
    e.preventDefault();
    if (walletAddress.trim() && !isValidEthAddress(walletAddress)) {
      setProfileSaved('Invalid Ethereum address (must start with 0x and be 42 characters).');
      return;
    }
    updateProfile({
      displayName: displayName.trim() || currentUser.displayName,
      walletAddress: walletAddress.trim() || undefined,
    });
    setProfileSaved('Profile & wallet updated.');
  };

  const handleSubmitKyc = (e: React.FormEvent) => {
    e.preventDefault();
    submitKycVerification({
      idType,
      frontFileName: frontFile || 'id_front.jpg',
      backFileName: backFile || 'id_back.jpg',
      selfieFileName: selfieFile || 'selfie.jpg',
    });
  };

  const handleTicket = (e: React.FormEvent) => {
    e.preventDefault();
    if (!subject.trim() || !message.trim()) return;
    createSupportTicket(subject.trim(), message.trim());
    setSubject('');
    setMessage('');
    setTicketSent(true);
  };

  return (
    <div className="space-y-7">
      <div className="flex flex-col justify-between gap-4 sm:flex-row sm:items-center">
        <div>
          <h1 className="text-2xl font-extrabold tracking-tight text-[#0F172A]">
            Profile, KYC &amp; Support
          </h1>
          <p className="mt-1 text-sm text-[#64748B]">
            Manage your identity verification, Ethereum wallet, and support requests.
          </p>
        </div>

        <button
          type="button"
          onClick={resetDemoData}
          className="inline-flex items-center gap-1.5 rounded-xl border border-[#E2E8F0] bg-white px-3.5 py-2 text-xs font-semibold text-[#475569] hover:border-[#1A73E8] hover:text-[#1A73E8]"
        >
          <RotateCcw className="h-3.5 w-3.5" />
          Reset Demo Data
        </button>
      </div>

      <div className="grid gap-6 lg:grid-cols-2">
        {/* Account & Wallet */}
        <form
          onSubmit={handleSaveProfile}
          className="space-y-4 rounded-[20px] border border-[#E2E8F0] bg-white p-6"
        >
          <div className="flex items-center gap-2 text-base font-extrabold text-[#0F172A]">
            <Wallet className="h-5 w-5 text-[#1A73E8]" />
            <span>Account &amp; Wallet Settings</span>
          </div>

          {profileSaved && (
            <div className="rounded-xl bg-[#F0FDF4] px-3.5 py-2 text-xs font-semibold text-[#15803D]">
              {profileSaved}
            </div>
          )}

          <div>
            <label className="mb-1 block text-xs font-semibold text-[#475569]">Display Name</label>
            <input
              type="text"
              value={displayName}
              onChange={(e) => setDisplayName(e.target.value)}
              className="w-full rounded-[10px] border border-[#E2E8F0] px-3.5 py-2.5 text-sm"
            />
          </div>

          <div>
            <label className="mb-1 block text-xs font-semibold text-[#475569]">
              Ethereum Wallet (Sepolia)
            </label>
            <input
              type="text"
              value={walletAddress}
              onChange={(e) => setWalletAddress(e.target.value)}
              placeholder="0x..."
              className="font-mono-num w-full rounded-[10px] border border-[#E2E8F0] px-3.5 py-2.5 text-sm"
            />
          </div>

          <button
            type="submit"
            className="rounded-[10px] bg-[#1A73E8] px-5 py-2.5 text-xs font-bold text-white"
          >
            Save Changes
          </button>
        </form>

        {/* Dual-sided KYC Verification */}
        <div className="rounded-[20px] border border-[#E2E8F0] bg-white p-6">
          <div className="flex items-center justify-between">
            <div className="flex items-center gap-2 text-base font-extrabold text-[#0F172A]">
              <ShieldCheck className="h-5 w-5 text-[#00A87E]" />
              <span>Identity Verification (KYC)</span>
            </div>
            <span
              className={`rounded-full px-3 py-1 text-xs font-bold capitalize ${
                currentUser.verificationStatus === 'verified'
                  ? 'bg-[#F0FDF4] text-[#16A34A]'
                  : currentUser.verificationStatus === 'pending'
                    ? 'bg-[#FFF8E1] text-[#D97706]'
                    : 'bg-[#F1F5F9] text-[#475569]'
              }`}
            >
              {currentUser.verificationStatus}
            </span>
          </div>

          {currentUser.verificationStatus === 'verified' ? (
            <div className="mt-5 flex items-center gap-3 rounded-xl bg-[#F0FDF4] p-4 text-xs font-semibold text-[#15803D]">
              <CheckCircle2 className="h-5 w-5 shrink-0" />
              <span>
                Your identity ({currentUser.verificationIdType || 'National ID Card'}) is verified.
                Full investment and fundraising limits are unlocked.
              </span>
            </div>
          ) : (
            <form onSubmit={handleSubmitKyc} className="mt-4 space-y-3">
              <div>
                <label className="mb-1 block text-xs font-semibold text-[#475569]">
                  Document Type
                </label>
                <select
                  value={idType}
                  onChange={(e) => setIdType(e.target.value)}
                  className="w-full rounded-[10px] border border-[#E2E8F0] px-3 py-2 text-xs"
                >
                  <option>National ID Card</option>
                  <option>Passport</option>
                  <option>Driver&apos;s License</option>
                </select>
              </div>
              <div className="grid grid-cols-3 gap-2">
                <label className="flex cursor-pointer flex-col items-center rounded-xl border border-dashed border-[#CBD5E1] bg-[#F8FAFC] p-3 text-center text-[11px] font-semibold text-[#475569] hover:border-[#1A73E8]">
                  <Upload className="mb-1 h-4 w-4 text-[#1A73E8]" />
                  <span>Front ID</span>
                  <input
                    type="file"
                    className="hidden"
                    onChange={(e) => setFrontFile(e.target.files?.[0]?.name || frontFile)}
                  />
                  <span className="mt-1 truncate text-[10px] text-[#94A3B8]">{frontFile}</span>
                </label>
                <label className="flex cursor-pointer flex-col items-center rounded-xl border border-dashed border-[#CBD5E1] bg-[#F8FAFC] p-3 text-center text-[11px] font-semibold text-[#475569] hover:border-[#1A73E8]">
                  <Upload className="mb-1 h-4 w-4 text-[#1A73E8]" />
                  <span>Back ID</span>
                  <input
                    type="file"
                    className="hidden"
                    onChange={(e) => setBackFile(e.target.files?.[0]?.name || backFile)}
                  />
                  <span className="mt-1 truncate text-[10px] text-[#94A3B8]">{backFile}</span>
                </label>
                <label className="flex cursor-pointer flex-col items-center rounded-xl border border-dashed border-[#CBD5E1] bg-[#F8FAFC] p-3 text-center text-[11px] font-semibold text-[#475569] hover:border-[#1A73E8]">
                  <Upload className="mb-1 h-4 w-4 text-[#1A73E8]" />
                  <span>Selfie</span>
                  <input
                    type="file"
                    className="hidden"
                    onChange={(e) => setSelfieFile(e.target.files?.[0]?.name || selfieFile)}
                  />
                  <span className="mt-1 truncate text-[10px] text-[#94A3B8]">{selfieFile}</span>
                </label>
              </div>
              <button
                type="submit"
                disabled={currentUser.verificationStatus === 'pending'}
                className="w-full rounded-[10px] bg-[#00C896] py-2.5 text-xs font-bold text-white disabled:opacity-60"
              >
                {currentUser.verificationStatus === 'pending'
                  ? 'Verification Pending Admin Review'
                  : 'Submit Verification Documents'}
              </button>
            </form>
          )}
        </div>
      </div>

      {/* Support & Notifications */}
      <div className="grid gap-6 lg:grid-cols-2">
        <div className="rounded-[20px] border border-[#E2E8F0] bg-white p-6">
          <div className="mb-4 flex items-center gap-2 text-base font-extrabold text-[#0F172A]">
            <LifeBuoy className="h-5 w-5 text-[#1A73E8]" />
            <span>Help &amp; Support</span>
          </div>

          {ticketSent && (
            <div className="mb-3 rounded-xl bg-[#F0FDF4] px-3.5 py-2 text-xs font-semibold text-[#15803D]">
              Support ticket submitted. An admin will respond shortly.
            </div>
          )}

          <form onSubmit={handleTicket} className="space-y-3">
            <input
              type="text"
              required
              value={subject}
              onChange={(e) => setSubject(e.target.value)}
              placeholder="Ticket subject..."
              className="w-full rounded-[10px] border border-[#E2E8F0] px-3.5 py-2 text-xs"
            />
            <textarea
              rows={3}
              required
              value={message}
              onChange={(e) => setMessage(e.target.value)}
              placeholder="Describe your question or issue..."
              className="w-full rounded-[10px] border border-[#E2E8F0] px-3.5 py-2 text-xs"
            />
            <button
              type="submit"
              className="rounded-[10px] bg-[#1A73E8] px-4 py-2 text-xs font-bold text-white"
            >
              Submit Ticket
            </button>
          </form>

          {myTickets.length > 0 && (
            <div className="mt-5 space-y-2.5 border-t border-[#E2E8F0] pt-4">
              {myTickets.map((t) => (
                <div key={t.id} className="rounded-xl bg-[#F8FAFC] p-3 text-xs">
                  <div className="flex justify-between font-bold text-[#0F172A]">
                    <span>{t.subject}</span>
                    <span className="capitalize text-[#1A73E8]">{t.status}</span>
                  </div>
                  {t.adminResponse && (
                    <p className="mt-1.5 text-[#16A34A]">Admin: {t.adminResponse}</p>
                  )}
                </div>
              ))}
            </div>
          )}
        </div>

        <div className="rounded-[20px] border border-[#E2E8F0] bg-white p-6">
          <div className="mb-4 flex items-center justify-between">
            <div className="flex items-center gap-2 text-base font-extrabold text-[#0F172A]">
              <Bell className="h-5 w-5 text-[#D97706]" />
              <span>Notifications</span>
            </div>
            <button
              type="button"
              onClick={markNotificationsRead}
              className="text-xs font-bold text-[#1A73E8] hover:underline"
            >
              Mark all read
            </button>
          </div>
          <div className="space-y-2.5">
            {notifications.slice(0, 8).map((n) => (
              <div
                key={n.id}
                className={`rounded-xl border p-3.5 text-xs ${
                  n.read ? 'border-[#E2E8F0] bg-[#F8FAFC]' : 'border-[#3B82F6]/30 bg-[#E8F0FE]/50'
                }`}
              >
                <div className="flex flex-wrap items-center justify-between gap-2 font-bold text-[#0F172A]">
                  <span>{n.title}</span>
                  <div className="flex items-center gap-2">
                    {n.emailSent && (
                      <span className="inline-flex items-center gap-1 rounded-full bg-[#DCFCE7] px-2 py-0.5 text-[10px] font-bold text-[#15803D]">
                        <Mail className="h-3 w-3" />
                        Email Sent
                      </span>
                    )}
                    <span className="text-[11px] font-normal text-[#64748B]">
                      {formatRelativeTime(n.createdAt)}
                    </span>
                  </div>
                </div>
                <p className="mt-1 text-[#475569]">{n.body}</p>
              </div>
            ))}
          </div>
        </div>
      </div>
    </div>
  );
};
