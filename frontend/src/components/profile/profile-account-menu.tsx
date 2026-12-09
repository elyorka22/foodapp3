'use client';

import { Handshake, Heart, Trash2 } from 'lucide-react';
import { ProfileMenuGroup } from '@/components/profile/profile-menu-group';
import { ProfileMenuRow } from '@/components/profile/profile-menu-row';
import { uz } from '@/lib/uz';

type Props = {
  onDeleteAccount?: () => void;
  showDeleteAccount?: boolean;
  showFavorites?: boolean;
};

export function ProfileAccountMenu({
  onDeleteAccount,
  showDeleteAccount = true,
  showFavorites = false,
}: Props) {
  return (
    <div className="mt-5 space-y-3">
      {showFavorites ? (
        <ProfileMenuGroup>
          <ProfileMenuRow
            icon={Heart}
            label={uz.favoritesTitle}
            href="/favorites"
            showDivider={false}
          />
        </ProfileMenuGroup>
      ) : null}
      <ProfileMenuGroup>
        <ProfileMenuRow
          icon={Handshake}
          label={uz.profilePartnership}
          href="/hamkorlik"
          showDivider={showDeleteAccount}
        />
        {showDeleteAccount ? (
          <ProfileMenuRow
            icon={Trash2}
            label={uz.deleteAccountPage}
            href={onDeleteAccount ? undefined : '/delete-account'}
            onClick={onDeleteAccount}
            showDivider={false}
          />
        ) : null}
      </ProfileMenuGroup>
    </div>
  );
}
