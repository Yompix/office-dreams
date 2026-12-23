package com.yompix.echo.core;

import java.util.*;
import org.signal.libsignal.protocol.*;
import org.signal.libsignal.protocol.ecc.*;
import org.signal.libsignal.protocol.groups.state.SenderKeyRecord;
import org.signal.libsignal.protocol.kem.*;
import org.signal.libsignal.protocol.state.*;

/** Ключи и сессии протокола Signal (libsignal). Свою криптографию не изобретаем — здесь только хранение. */
final class Keys implements SignalProtocolStore {
    private static final long WEEK = 7 * 86400_000L;
    private final Store db; private IdentityKeyPair me;
    Keys(Store db) { this.db = db; byte[] b = db.get("me", "identity"); try { if (b != null) me = new IdentityKeyPair(b); } catch (InvalidKeyException e) { throw new IllegalStateException(e); } }

    boolean ready() { return me != null; }
    void create() { me = IdentityKeyPair.generate(); db.put("me", "identity", me.serialize()); }

    /** Открытая часть ключей для начала переписки. Раз в неделю — новые, старые живут ещё месяц. */
    PreKeyBundle bundle(long now) {
        int id = (int) (now / WEEK); try {
            if (!containsSignedPreKey(id)) {
                ECPrivateKey k = ECPrivateKey.generate(); ECKeyPair p = new ECKeyPair(k.publicKey(), k);
                storeSignedPreKey(id, new SignedPreKeyRecord(id, now, p, me.getPrivateKey().calculateSignature(p.getPublicKey().serialize())));
                KEMKeyPair q = KEMKeyPair.generate(KEMKeyType.KYBER_1024);
                storeKyberPreKey(id, new KyberPreKeyRecord(id, now, q, me.getPrivateKey().calculateSignature(q.getPublicKey().serialize())));
                for (String s : db.keys("spk")) if (Integer.parseInt(s) < id - 4) { db.del("spk", s); db.del("kpk", s); }
            }
            SignedPreKeyRecord s = loadSignedPreKey(id); KyberPreKeyRecord q = loadKyberPreKey(id);
            return new PreKeyBundle(1, 1, PreKeyBundle.NULL_PRE_KEY_ID, null, id, s.getKeyPair().getPublicKey(), s.getSignature(), me.getPublicKey(), id, q.getKeyPair().getPublicKey(), q.getSignature());
        } catch (InvalidKeyIdException | InvalidKeyException e) { throw new IllegalStateException(e); }
    }
    static byte[] pack(PreKeyBundle b) { return new Bin.W().i32(b.getSignedPreKeyId()).bytes(b.getSignedPreKey().serialize()).bytes(b.getSignedPreKeySignature()).i32(b.getKyberPreKeyId()).bytes(b.getKyberPreKey().serialize()).bytes(b.getKyberPreKeySignature()).done(); }
    static PreKeyBundle unpack(byte[] x, IdentityKey who) throws java.io.IOException, InvalidKeyException {
        Bin.R r = new Bin.R(x); int s = r.i32(); ECPublicKey sk = new ECPublicKey(r.bytes()); byte[] ss = r.bytes(); int k = r.i32(); KEMPublicKey kk = new KEMPublicKey(r.bytes()); byte[] ks = r.bytes();
        return new PreKeyBundle(1, 1, PreKeyBundle.NULL_PRE_KEY_ID, null, s, sk, ss, who, k, kk, ks);
    }

    public IdentityKeyPair getIdentityKeyPair() { return me; }
    public int getLocalRegistrationId() { return 1; }
    public IdentityKeyStore.IdentityChange saveIdentity(SignalProtocolAddress a, IdentityKey k) { return IdentityKeyStore.IdentityChange.NEW_OR_UNCHANGED; }
    /** Адрес — это хеш самого ключа, поэтому подменить ключ у существующего друга нельзя. */
    public boolean isTrustedIdentity(SignalProtocolAddress a, IdentityKey k, IdentityKeyStore.Direction d) { return Engine.idOf(k.serialize()).equals(a.getName()); }
    public IdentityKey getIdentity(SignalProtocolAddress a) { return null; }

    public SessionRecord loadSession(SignalProtocolAddress a) { byte[] b = db.get("ses", a.getName()); try { return b == null ? null : new SessionRecord(b); } catch (InvalidMessageException e) { return null; } }
    public List<SessionRecord> loadExistingSessions(List<SignalProtocolAddress> l) throws NoSessionException { List<SessionRecord> r = new ArrayList<>(); for (SignalProtocolAddress a : l) { SessionRecord s = loadSession(a); if (s == null) throw new NoSessionException(a, "нет сессии"); r.add(s); } return r; }
    public List<Integer> getSubDeviceSessions(String n) { return new ArrayList<>(); }
    public void storeSession(SignalProtocolAddress a, SessionRecord r) { db.put("ses", a.getName(), r.serialize()); }
    public boolean containsSession(SignalProtocolAddress a) { return db.get("ses", a.getName()) != null; }
    public void deleteSession(SignalProtocolAddress a) { db.del("ses", a.getName()); }
    public void deleteAllSessions(String n) { db.del("ses", n); }

    public PreKeyRecord loadPreKey(int id) throws InvalidKeyIdException { throw new InvalidKeyIdException("нет"); }
    public void storePreKey(int id, PreKeyRecord r) { }
    public boolean containsPreKey(int id) { return false; }
    public void removePreKey(int id) { }

    private static String n(int id) { return String.format(Locale.ROOT, "%010d", id); }
    public SignedPreKeyRecord loadSignedPreKey(int id) throws InvalidKeyIdException { byte[] b = db.get("spk", n(id)); try { if (b != null) return new SignedPreKeyRecord(b); } catch (InvalidMessageException e) { } throw new InvalidKeyIdException("нет ключа " + id); }
    public List<SignedPreKeyRecord> loadSignedPreKeys() { List<SignedPreKeyRecord> r = new ArrayList<>(); for (String s : db.keys("spk")) try { r.add(loadSignedPreKey(Integer.parseInt(s))); } catch (InvalidKeyIdException e) { } return r; }
    public void storeSignedPreKey(int id, SignedPreKeyRecord r) { db.put("spk", n(id), r.serialize()); }
    public boolean containsSignedPreKey(int id) { return db.get("spk", n(id)) != null; }
    public void removeSignedPreKey(int id) { db.del("spk", n(id)); }

    public KyberPreKeyRecord loadKyberPreKey(int id) throws InvalidKeyIdException { byte[] b = db.get("kpk", n(id)); try { if (b != null) return new KyberPreKeyRecord(b); } catch (InvalidMessageException e) { } throw new InvalidKeyIdException("нет ключа " + id); }
    public List<KyberPreKeyRecord> loadKyberPreKeys() { List<KyberPreKeyRecord> r = new ArrayList<>(); for (String s : db.keys("kpk")) try { r.add(loadKyberPreKey(Integer.parseInt(s))); } catch (InvalidKeyIdException e) { } return r; }
    public void storeKyberPreKey(int id, KyberPreKeyRecord r) { db.put("kpk", n(id), r.serialize()); }
    public boolean containsKyberPreKey(int id) { return db.get("kpk", n(id)) != null; }
    /** Ключ недели общий для всех, поэтому запоминаем начала переписок: повтор старого начала не пройдёт. */
    public void markKyberPreKeyUsed(int id, int spk, ECPublicKey base) throws ReusedBaseKeyException { String k = n(id) + Bin.hex(Bin.sha(base.serialize())); if (db.get("base", k) != null) throw new ReusedBaseKeyException(); db.put("base", k, new byte[0]); }

    public void storeSenderKey(SignalProtocolAddress a, UUID u, SenderKeyRecord r) { throw new UnsupportedOperationException(); }
    public SenderKeyRecord loadSenderKey(SignalProtocolAddress a, UUID u) { return null; }
}
