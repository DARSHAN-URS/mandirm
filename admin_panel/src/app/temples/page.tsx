'use client';

import { useState, useEffect } from 'react';
import { supabase } from '@/lib/supabase/client';
import { useAdminLanguage } from '@/context/AdminLanguageContext';
import { autoTranslateText } from '@/lib/autoTranslate';
import SystemImageUpload from '@/components/common/SystemImageUpload';

interface FAQItem {
  question: string;
  answer: string;
  question_hi?: string;
  answer_hi?: string;
}

interface Temple {
  id: string;
  name: string;
  name_hi?: string;
  deity: string;
  deity_hi?: string;
  city: string;
  city_hi?: string;
  state: string;
  state_hi?: string;
  address: string;
  description: string;
  description_hi?: string;
  history?: string;
  history_hi?: string;
  significance?: string;
  significance_hi?: string;
  image_url: string;
  live_darshan_url?: string;
  darshan_timings: string;
  aarti_timings: string;
  rating?: number;
  reviews_count?: number;
  is_featured?: boolean;
  faqs?: FAQItem[];
  save_temple_enabled?: boolean;
  save_temple_note?: string;
}

const TEMPLE_IMAGE_PRESETS = [
  { label: 'Kashi Vishwanath', url: '/images/temples/kashi_vishwanath.jpg' },
  { label: 'Tirupati Balaji', url: '/images/temples/tirupati_balaji.jpg' },
  { label: 'Siddhivinayak', url: '/images/temples/siddhivinayak.jpg' },
  { label: 'Mahakaleshwar', url: '/images/temples/mahakaleshwar.jpg' },
  { label: 'Vaishno Devi', url: '/images/temples/vaishno_devi.jpg' },
  { label: 'Somnath Jyotirlinga', url: '/images/temples/somnath.jpg' },
];

const DEFAULT_TEMPLE_FAQS: FAQItem[] = [
  {
    question: "What are the timings for Darshan and Aarti at this temple?",
    question_hi: "इस पावन मंदिर में दर्शन एवं आरती का क्या समय है?",
    answer: "Darshan is typically open throughout the day from morning 04:00 AM to night 11:00 PM. Special Mangala and Sandhya Aartis are performed by the chief priests at sanctified hours.",
    answer_hi: "दर्शन प्रातः 04:00 बजे से रात्रि 11:00 बजे तक खुले रहते हैं। मुख्य पुजारियों द्वारा मंगला, भोग और संध्या आरती विशिष्ट मुहूर्तों पर संपन्न कराई जाती है।"
  },
  {
    question: "How can I book an online Puja or Gotra Sankalp at this Mandir?",
    question_hi: "मैं इस मंदिर में अपने नाम-गोत्र से ऑनलाइन पूजा कैसे बुक कर सकता हूँ?",
    answer: "Simply click 'Book Online Puja', choose your seva and package, and enter your family members' names and Gotra. Verified temple priests perform the ritual on your behalf.",
    answer_hi: "बस 'पूजा बुक करें' पर क्लिक करें, अपनी पूजा सेवा चुनें और अपने परिजनों के नाम व गोत्र दर्ज करें। तीर्थ पुरोहित आपके निमित्त सस्वर संकल्प लेंगे।"
  },
  {
    question: "Will I receive physical prasad at my doorstep?",
    question_hi: "क्या मुझे पूजा या चढ़ावा के बाद घर पर प्रसाद प्राप्त होगा?",
    answer: "Yes, sanctified dry prasad, temple vibhuti/chandan, and sacred raksha-sutra are packed securely and dispatched via express courier to your delivery address.",
    answer_hi: "हाँ, अभिमंत्रित सूखा मेवा प्रसाद, मंदिर की भस्म/चंदन और पावन रक्षा सूत्र सुरक्षित सीलबंद पैकेज में आपके घर कूरियर द्वारा भेजा जाता है।"
  },
  {
    question: "Can I watch the puja or darshan recording?",
    question_hi: "क्या मुझे पूजा का वीडियो प्रमाण प्राप्त होगा?",
    answer: "Yes, a personalized WhatsApp video recording featuring your Gotra recitation and the priest's sankalp is sent directly to your WhatsApp number within 24-48 hours.",
    answer_hi: "हाँ, आपके नाम-गोत्र के सस्वर उच्चारण और संकल्प का व्यक्तिगत वीडियो 24-48 घंटों के भीतर सीधे आपके व्हाट्सएप नंबर पर भेजा जाता है।"
  }
];

export default function TemplesPage() {
  const { isHindi } = useAdminLanguage();
  const [temples, setTemples] = useState<Temple[]>([]);
  const [allChadhawa, setAllChadhawa] = useState<any[]>([]);
  const [linkedChadhawaIds, setLinkedChadhawaIds] = useState<string[]>([]);
  const [isLoading, setIsLoading] = useState(true);
  const [isSubmitting, setIsSubmitting] = useState(false);
  const [search, setSearch] = useState('');
  const [selectedTemple, setSelectedTemple] = useState<Temple | null>(null);
  const [isModalOpen, setIsModalOpen] = useState(false);
  const [errorMsg, setErrorMsg] = useState<string | null>(null);
  const [successToast, setSuccessToast] = useState<string | null>(null);
  const [deleteId, setDeleteId] = useState<string | null>(null);
  const [modalTab, setModalTab] = useState<'basic' | 'heritage' | 'faqs' | 'chadhawa'>('basic');
  const [showCustomChadhawaForm, setShowCustomChadhawaForm] = useState(false);
  const [savingCustomChadhawa, setSavingCustomChadhawa] = useState(false);
  const [customChadhawaError, setCustomChadhawaError] = useState<string | null>(null);
  const [customChadhawa, setCustomChadhawa] = useState({
    title: '',
    title_hi: '',
    category: 'Special Bhog',
    price: '',
    description: '',
    description_hi: '',
    image_url: '/images/chadhawa/chadhawa_akhand_jyoti.jpg',
  });

  // Form State with bilingual & Sri Mandir full details
  const [formData, setFormData] = useState({
    name: '',
    name_hi: '',
    deity: '',
    deity_hi: '',
    city: '',
    city_hi: '',
    state: '',
    state_hi: '',
    address: '',
    description: '',
    description_hi: '',
    history: '',
    history_hi: '',
    significance: '',
    significance_hi: '',
    image_url: '',
    live_darshan_url: '',
    darshan_timings: '',
    aarti_timings: '',
    is_featured: true,
    faqs: [] as FAQItem[],
    save_temple_enabled: false,
    save_temple_note: '',
  });

  const [formErrors, setFormErrors] = useState<Record<string, string>>({});

  useEffect(() => {
    fetchTemples();
    fetchChadhawaList();
  }, []);

  const fetchChadhawaList = async () => {
    try {
      const res = await fetch('/api/chadhawa', { cache: 'no-store' });
      const json = await res.json();
      if (json.success && Array.isArray(json.data)) {
        setAllChadhawa(json.data);
        return;
      }
      const { data } = await supabase.from('chadhawa_offerings').select('*').order('title');
      if (data && data.length > 0) {
        setAllChadhawa(
          data.filter(
            (item: any) =>
              String(item.category || '').toLowerCase() !== 'event' &&
              String(item.category || '').toLowerCase() !== 'samagri'
          )
        );
      }
    } catch (_) { }
  };

  const handleCreateCustomChadhawa = async () => {
    if (!customChadhawa.title.trim() || !customChadhawa.price || !customChadhawa.description.trim()) {
      setCustomChadhawaError(
        isHindi
          ? 'कृपया चढ़ावा का नाम, मूल्य (₹) और विवरण दर्ज करें।'
          : 'Please enter title, price (₹), and description.'
      );
      return;
    }
    setSavingCustomChadhawa(true);
    setCustomChadhawaError(null);
    try {
      const res = await fetch('/api/chadhawa', {
        method: 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({
          title: customChadhawa.title.trim(),
          title_hi: customChadhawa.title_hi.trim() || undefined,
          temple_id: selectedTemple?.id || undefined,
          temple_name: formData.name.trim() || selectedTemple?.name || 'Sacred Mandir',
          temple_name_hi: formData.name_hi.trim() || undefined,
          category: customChadhawa.category,
          price: Number(customChadhawa.price),
          description: customChadhawa.description.trim(),
          description_hi: customChadhawa.description_hi.trim() || undefined,
          image_url: customChadhawa.image_url.trim() || '/images/chadhawa/chadhawa_akhand_jyoti.jpg',
          is_active: true,
        }),
      });
      const json = await res.json();
      if (!res.ok || !json.success) {
        throw new Error(json.error || 'Failed to create custom Chadhawa');
      }
      const created = json.data;
      setAllChadhawa((prev) => [created, ...prev]);
      setLinkedChadhawaIds((prev) => (prev.includes(created.id) ? prev : [...prev, created.id]));
      setShowCustomChadhawaForm(false);
      setCustomChadhawa({
        title: '',
        title_hi: '',
        category: 'Special Bhog',
        price: '',
        description: '',
        description_hi: '',
        image_url: '/images/chadhawa/chadhawa_akhand_jyoti.jpg',
      });
      showToast(
        isHindi
          ? 'कस्टम चढ़ावा जोड़ा गया और मंदिर से संबद्ध किया गया!'
          : 'Custom Chadhawa created and linked to this temple!'
      );
    } catch (err: any) {
      setCustomChadhawaError(err.message || 'Error creating Chadhawa');
    } finally {
      setSavingCustomChadhawa(false);
    }
  };

  const fetchTemples = async () => {
    try {
      const cached = sessionStorage.getItem('mandirm_admin_temples_cache');
      if (cached) {
        const parsed = JSON.parse(cached);
        if (Array.isArray(parsed) && parsed.length > 0) {
          setTemples(parsed);
          setIsLoading(false);
        }
      }
    } catch (_) { }

    if (temples.length === 0) setIsLoading(true);
    try {
      const res = await fetch('/api/temples');
      const json = await res.json();
      if (json.success && Array.isArray(json.data) && json.data.length > 0) {
        setTemples(json.data);
        try {
          sessionStorage.setItem('mandirm_admin_temples_cache', JSON.stringify(json.data));
        } catch (_) { }
      } else {
        const { data } = await supabase.from('temples').select('*').order('name');
        setTemples((data as Temple[]) || []);
      }
    } catch (e) {
      const { data } = await supabase.from('temples').select('*').order('name');
      setTemples((data as Temple[]) || []);
    } finally {
      setIsLoading(false);
    }
  };

  const showToast = (msg: string) => {
    setSuccessToast(msg);
    setTimeout(() => setSuccessToast(null), 3500);
  };

  const handleAutoFillHindi = () => {
    setFormData((prev) => ({
      ...prev,
      name_hi: prev.name_hi.trim() ? prev.name_hi : autoTranslateText(prev.name),
      deity_hi: prev.deity_hi.trim() ? prev.deity_hi : autoTranslateText(prev.deity),
      city_hi: prev.city_hi.trim() ? prev.city_hi : autoTranslateText(prev.city),
      state_hi: prev.state_hi.trim() ? prev.state_hi : autoTranslateText(prev.state),
      description_hi: prev.description_hi.trim() ? prev.description_hi : autoTranslateText(prev.description),
      history_hi: prev.history_hi.trim() ? prev.history_hi : autoTranslateText(prev.history),
      significance_hi: prev.significance_hi.trim() ? prev.significance_hi : autoTranslateText(prev.significance || prev.description),
      faqs: prev.faqs.map((f) => ({
        ...f,
        question_hi: f.question_hi?.trim() ? f.question_hi : autoTranslateText(f.question),
        answer_hi: f.answer_hi?.trim() ? f.answer_hi : autoTranslateText(f.answer),
      })),
    }));
    showToast(isHindi ? 'हिन्दी अनुवाद स्वतः तैयार कर लिया गया!' : 'Hindi translations auto-filled!');
  };

  const addFaq = () => {
    setFormData((prev) => ({
      ...prev,
      faqs: [...prev.faqs, { question: '', answer: '', question_hi: '', answer_hi: '' }],
    }));
  };

  const updateFaq = (index: number, field: keyof FAQItem, val: string) => {
    setFormData((prev) => {
      const updated = [...prev.faqs];
      updated[index] = { ...updated[index], [field]: val };
      return { ...prev, faqs: updated };
    });
  };

  const removeFaq = (index: number) => {
    setFormData((prev) => ({
      ...prev,
      faqs: prev.faqs.filter((_, i) => i !== index),
    }));
  };

  const loadDefaultFaqs = () => {
    setFormData((prev) => ({
      ...prev,
      faqs: DEFAULT_TEMPLE_FAQS,
    }));
    showToast(isHindi ? 'डिफ़ॉल्ट तीर्थ FAQ लोड हो गए!' : 'Default Temple FAQs loaded!');
  };

  const validateForm = () => {
    const errs: Record<string, string> = {};
    if (!formData.name.trim()) errs.name = isHindi ? 'मंदिर का नाम अनिवार्य है' : 'Temple name is required';
    if (!formData.deity.trim()) errs.deity = isHindi ? 'प्रधान देवता का नाम अनिवार्य है' : 'Deity name is required';
    if (!formData.city.trim()) errs.city = isHindi ? 'तीर्थ नगर अनिवार्य है' : 'City is required';
    if (!formData.state.trim()) errs.state = isHindi ? 'राज्य अनिवार्य है' : 'State is required';
    if (!formData.description.trim()) errs.description = isHindi ? 'मंदिर का विवरण अनिवार्य है' : 'Sanctum description is required';
    if (!formData.image_url.trim()) errs.image_url = isHindi ? 'फोटो URL अनिवार्य है' : 'Temple image URL is required';
    if (!formData.darshan_timings.trim()) errs.darshan_timings = isHindi ? 'दर्शन समय अनिवार्य है' : 'Darshan timings are required';
    if (!formData.aarti_timings.trim()) errs.aarti_timings = isHindi ? 'आरती समय अनिवार्य है' : 'Aarti timings are required';
    setFormErrors(errs);
    return Object.keys(errs).length === 0;
  };

  const handleSave = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!validateForm()) return;

    setIsSubmitting(true);
    setErrorMsg(null);

    const nameTrim = formData.name.trim();
    const deityTrim = formData.deity.trim();
    const cityTrim = formData.city.trim();
    const stateTrim = formData.state.trim();
    const descTrim = formData.description.trim();

    // Auto-derive Hindi translations if left blank
    const nameHi = formData.name_hi.trim() || autoTranslateText(nameTrim);
    const deityHi = formData.deity_hi.trim() || autoTranslateText(deityTrim);
    const cityHi = formData.city_hi.trim() || autoTranslateText(cityTrim);
    const stateHi = formData.state_hi.trim() || autoTranslateText(stateTrim);
    const descHi = formData.description_hi.trim() || autoTranslateText(descTrim);
    const historyHi = formData.history_hi.trim() || (formData.history ? autoTranslateText(formData.history.trim()) : undefined);
    const sigHi = formData.significance_hi.trim() || (formData.significance ? autoTranslateText(formData.significance.trim()) : undefined);

    // Sanitize image URL so broken local paths never break the UI
    let safeImageUrl = formData.image_url.trim();
    if (!safeImageUrl || safeImageUrl.includes('fakepath') || safeImageUrl.startsWith('C:\\') || safeImageUrl.startsWith('D:\\')) {
      const d = (deityTrim + ' ' + nameTrim).toLowerCase();
      if (d.includes('baglamukhi') || d.includes('devi') || d.includes('durga') || d.includes('mata')) {
        safeImageUrl = '/images/temples/vaishno_devi.jpg';
      } else {
        safeImageUrl = '/images/temples/kashi_vishwanath.jpg';
      }
    }

    const safeFaqs = formData.faqs.map(f => ({
      ...f,
      question_hi: f.question_hi?.trim() || autoTranslateText(f.question),
      answer_hi: f.answer_hi?.trim() || autoTranslateText(f.answer),
    }));

    const payload = {
      ...(selectedTemple ? { id: selectedTemple.id } : { id: `temple_${Date.now()}` }),
      name: nameTrim,
      name_hi: nameHi || undefined,
      deity: deityTrim,
      deity_hi: deityHi || undefined,
      city: cityTrim,
      city_hi: cityHi || undefined,
      state: stateTrim,
      state_hi: stateHi || undefined,
      address: formData.address.trim() || `${cityTrim}, ${stateTrim}`,
      description: descTrim,
      description_hi: descHi || undefined,
      history: formData.history.trim() || undefined,
      history_hi: historyHi || undefined,
      significance: formData.significance.trim() || undefined,
      significance_hi: sigHi || undefined,
      image_url: safeImageUrl,
      live_darshan_url: formData.live_darshan_url.trim() || null,
      darshan_timings: formData.darshan_timings.trim(),
      aarti_timings: formData.aarti_timings.trim(),
      is_featured: formData.is_featured,
      faqs: safeFaqs,
      save_temple_enabled: formData.save_temple_enabled,
      save_temple_note: formData.save_temple_note.trim() || undefined,
    };

    try {
      const res = await fetch('/api/temples', {
        method: selectedTemple ? 'PUT' : 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify(payload),
      });

      const json = await res.json();
      if (!res.ok) throw new Error(json.error || 'Failed to save temple');

      const targetId = selectedTemple ? selectedTemple.id : payload.id;
      const targetName = formData.name.trim();
      const targetNameHi = formData.name_hi.trim() || targetName;

      // Sync linked Chadhawa offerings to this temple
      if (linkedChadhawaIds.length > 0) {
        await supabase
          .from('chadhawa_offerings')
          .update({
            temple_id: targetId,
            temple_name: targetName,
            temple_name_hi: targetNameHi,
          })
          .in('id', linkedChadhawaIds);
      }

      showToast(
        selectedTemple
          ? (isHindi ? 'मंदिर विवरण एवं संबद्ध चढ़ावे सफलतापूर्वक सुरक्षित हुए!' : 'Temple & linked Chadhawa saved successfully!')
          : (isHindi ? 'नया पवित्र तीर्थ एवं चढ़ावे सफलतापूर्वक सूचीबद्ध हुए!' : 'New temple & linked Chadhawa listed successfully!')
      );
      setIsModalOpen(false);
      setSelectedTemple(null);
      fetchTemples();
      fetchChadhawaList();
    } catch (err: any) {
      const { error: sbErr } = await supabase.from('temples').upsert(payload);
      if (!sbErr) {
        const targetId = selectedTemple ? selectedTemple.id : payload.id;
        if (linkedChadhawaIds.length > 0) {
          await supabase
            .from('chadhawa_offerings')
            .update({
              temple_id: targetId,
              temple_name: formData.name.trim(),
              temple_name_hi: formData.name_hi.trim() || undefined,
            })
            .in('id', linkedChadhawaIds);
        }

        showToast(isHindi ? 'मंदिर डेटाबेस में सुरक्षित हो गया!' : 'Temple saved to database!');
        setIsModalOpen(false);
        setSelectedTemple(null);
        fetchTemples();
        fetchChadhawaList();
      } else {
        setErrorMsg(err.message || sbErr.message || (isHindi ? 'त्रुटि उत्पन्न हुई' : 'Error saving temple'));
      }
    } finally {
      setIsSubmitting(false);
    }
  };

  const handleDelete = async (id: string) => {
    try {
      const res = await fetch(`/api/temples?id=${id}`, { method: 'DELETE' });
      if (!res.ok) {
        await supabase.from('temples').delete().eq('id', id);
      }
      showToast(isHindi ? 'मंदिर सूची से हटाया गया।' : 'Temple listing removed.');
      setDeleteId(null);
      fetchTemples();
    } catch (_) {
      await supabase.from('temples').delete().eq('id', id);
      fetchTemples();
    }
  };

  const openAdd = () => {
    setSelectedTemple(null);
    setLinkedChadhawaIds([]);
    setFormData({
      name: '',
      name_hi: '',
      deity: '',
      deity_hi: '',
      city: '',
      city_hi: '',
      state: '',
      state_hi: '',
      address: '',
      description: '',
      description_hi: '',
      history: '',
      history_hi: '',
      significance: '',
      significance_hi: '',
      image_url: '',
      live_darshan_url: '',
      darshan_timings: '',
      aarti_timings: '',
      is_featured: true,
      faqs: [],
      save_temple_enabled: false,
      save_temple_note: '',
    });
    setFormErrors({});
    setErrorMsg(null);
    setModalTab('basic');
    setIsModalOpen(true);
  };

  const openEdit = (temple: Temple) => {
    setSelectedTemple(temple);
    const preLinked = allChadhawa
      .filter((c) => c.temple_id === temple.id || (c.temple_name && temple.name && c.temple_name.toLowerCase() === temple.name.toLowerCase()))
      .map((c) => c.id);
    setLinkedChadhawaIds(preLinked);

    setFormData({
      name: temple.name,
      name_hi: temple.name_hi || '',
      deity: temple.deity,
      deity_hi: temple.deity_hi || '',
      city: temple.city,
      city_hi: temple.city_hi || '',
      state: temple.state,
      state_hi: temple.state_hi || '',
      address: temple.address || '',
      description: temple.description,
      description_hi: temple.description_hi || '',
      history: temple.history || '',
      history_hi: temple.history_hi || '',
      significance: temple.significance || '',
      significance_hi: temple.significance_hi || '',
      image_url: temple.image_url,
      live_darshan_url: temple.live_darshan_url || '',
      darshan_timings: temple.darshan_timings || '',
      aarti_timings: temple.aarti_timings || '',
      is_featured: temple.is_featured ?? true,
      faqs: temple.faqs && temple.faqs.length > 0 ? temple.faqs : [],
      save_temple_enabled: Boolean(temple.save_temple_enabled),
      save_temple_note: temple.save_temple_note || '',
    });
    setFormErrors({});
    setErrorMsg(null);
    setModalTab('basic');
    setIsModalOpen(true);
  };

  const handleToggleSaveTemple = async (temple: Temple) => {
    const nextVal = !Boolean(temple.save_temple_enabled);
    try {
      const res = await fetch('/api/temples', {
        method: 'PUT',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ id: temple.id, save_temple_enabled: nextVal }),
      });
      if (!res.ok) throw new Error('Failed to update Save Temple status');
      setTemples((prev) =>
        prev.map((t) => (t.id === temple.id ? { ...t, save_temple_enabled: nextVal } : t))
      );
      showToast(
        nextVal
          ? isHindi
            ? `"${temple.name}" को Save Temple सूची में जोड़ा गया!`
            : `"${temple.name}" added to Save Temple page!`
          : isHindi
            ? `"${temple.name}" को Save Temple सूची से हटाया गया।`
            : `"${temple.name}" removed from Save Temple page.`
      );
    } catch (err: any) {
      setErrorMsg(err.message || 'Error updating Save Temple');
    }
  };

  const filteredTemples = temples.filter((t) => {
    const q = search.toLowerCase();
    return (
      t.name.toLowerCase().includes(q) ||
      (t.name_hi && t.name_hi.toLowerCase().includes(q)) ||
      t.deity.toLowerCase().includes(q) ||
      t.city.toLowerCase().includes(q) ||
      t.state.toLowerCase().includes(q)
    );
  });

  return (
    <div className="space-y-6">
      {/* Toast Notification */}
      {successToast && (
        <div className="fixed top-6 right-6 z-50 bg-emerald-600 text-white font-bold text-xs px-4 py-3 rounded-xl shadow-xl flex items-center gap-2 animate-in slide-in-from-top-2">
          <span>✓</span>
          <span>{successToast}</span>
        </div>
      )}

      {/* Page Header */}
      <div className="flex flex-col sm:flex-row sm:items-center justify-between gap-4 bg-white p-5 rounded-2xl border border-gray-200 shadow-xs">
        <div>
          <div className="inline-flex items-center gap-1.5 bg-amber-50 text-amber-800 border border-amber-200/80 px-2.5 py-0.5 rounded-full text-xs font-semibold mb-1">
            <span>🛕 {isHindi ? 'पवित्र तीर्थ प्रबंधन' : 'Holy Temples Directory'}</span>
          </div>
          <h1 className="text-xl sm:text-2xl font-bold font-cinzel text-gray-900">
            {isHindi ? 'पवित्र तीर्थ एवं ज्योतिर्लिंग' : 'Sacred Temples & Jyotirlingas'}
          </h1>
          <p className="text-xs text-gray-500 mt-0.5">
            {isHindi
              ? 'समस्त ज्योतिर्लिंगों, शक्तिपीठों, आरती समय, पौराणिक इतिहास व FAQ का पूर्ण प्रबंधन'
              : 'Direct production management of Jyotirlingas, Shaktipeeths, timings, heritage & FAQs'}
          </p>
        </div>

        <button
          onClick={openAdd}
          className="px-4 py-2.5 bg-mandir-maroon hover:bg-mandir-maroon-dark text-white font-bold text-xs rounded-xl shadow-md transition-all flex items-center justify-center gap-2 active:scale-95 shrink-0"
        >
          <span>✨</span>
          <span>{isHindi ? '+ नया तीर्थ जोड़ें' : '+ Add New Temple'}</span>
        </button>
      </div>

      {/* Search Bar */}
      <div className="bg-white p-3 rounded-2xl border border-gray-200 shadow-xs">
        <div className="relative">
          <input
            type="text"
            placeholder={isHindi ? 'तीर्थ खोजें (मंदिर, प्रधान देवता, नगर, राज्य)...' : 'Search temples by name, deity, city, state...'}
            value={search}
            onChange={(e) => setSearch(e.target.value)}
            className="w-full pl-9 pr-3 py-2 bg-gray-50 border border-gray-200 rounded-xl text-xs focus:bg-white focus:outline-none focus:ring-1 focus:ring-mandir-maroon"
          />
          <span className="absolute left-3 top-2.5 text-gray-400 text-xs">🔍</span>
        </div>
      </div>

      {/* Temples Grid */}
      {isLoading ? (
        <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 gap-4">
          {[1, 2, 3, 4, 5, 6].map((i) => (
            <div key={i} className="bg-white rounded-2xl p-4 border border-gray-200 h-64 animate-pulse" />
          ))}
        </div>
      ) : filteredTemples.length === 0 ? (
        <div className="bg-white rounded-2xl p-12 text-center border border-gray-200 shadow-xs">
          <span className="text-4xl block mb-2">🛕</span>
          <h3 className="font-bold text-gray-800 text-sm">
            {isHindi ? 'कोई तीर्थ नहीं मिला' : 'No Sacred Temples Found'}
          </h3>
          <p className="text-xs text-gray-500 mt-1">
            {isHindi ? 'कृपया अपनी खोज बदलें अथवा नया तीर्थ जोड़ें।' : 'Try refining your search filter or add a new temple.'}
          </p>
          <button
            onClick={openAdd}
            className="mt-4 px-4 py-2 bg-mandir-maroon text-white font-bold text-xs rounded-xl shadow-xs"
          >
            {isHindi ? '+ नया तीर्थ जोड़ें' : '+ Add Temple'}
          </button>
        </div>
      ) : (
        <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 gap-5">
          {filteredTemples.map((temple) => (
            <div
              key={temple.id}
              className="bg-white rounded-2xl border border-gray-200 p-4 shadow-xs hover:shadow-md transition-all flex flex-col justify-between"
            >
              <div>
                <div className="relative h-44 w-full rounded-xl overflow-hidden bg-gray-50 mb-3 border border-gray-100">
                  <img
                    src={temple.image_url}
                    alt={temple.name}
                    className="w-full h-full object-cover transition-transform duration-300 hover:scale-105"
                  />
                  <span className="absolute top-2 left-2 bg-mandir-maroon text-white text-[10px] font-bold px-2 py-0.5 rounded shadow">
                    🕉️ {isHindi && temple.deity_hi ? temple.deity_hi : temple.deity}
                  </span>
                  <span className="absolute bottom-2 left-2 bg-black/70 backdrop-blur-md text-amber-200 text-[10px] font-bold px-2 py-0.5 rounded shadow">
                    📍 {isHindi && temple.city_hi ? temple.city_hi : temple.city}, {isHindi && temple.state_hi ? temple.state_hi : temple.state}
                  </span>
                </div>

                <h3 className="font-bold text-sm text-gray-900 line-clamp-1">
                  {isHindi && temple.name_hi ? temple.name_hi : temple.name}
                </h3>
                {temple.name_hi && !isHindi && (
                  <p className="text-[10px] text-amber-800 font-medium line-clamp-1">{temple.name_hi}</p>
                )}

                <p className="text-xs text-gray-500 mt-2 line-clamp-2 leading-relaxed">
                  {isHindi && temple.description_hi ? temple.description_hi : temple.description}
                </p>

                {/* Info Badges */}
                <div className="mt-3 pt-2 border-t border-gray-100 flex flex-wrap gap-1.5 text-[10px]">
                  <span className="bg-amber-50 text-amber-900 px-2 py-0.5 rounded-md">
                    ⏰ {isHindi ? 'दर्शन:' : 'Darshan:'} {temple.darshan_timings}
                  </span>
                  {temple.faqs && temple.faqs.length > 0 && (
                    <span className="bg-emerald-50 text-emerald-800 font-bold px-2 py-0.5 rounded-md">
                      ✓ {temple.faqs.length} FAQs
                    </span>
                  )}
                  <button
                    type="button"
                    onClick={() => handleToggleSaveTemple(temple)}
                    className={`px-2 py-0.5 rounded-md font-bold transition-colors ${temple.save_temple_enabled
                        ? 'bg-mandir-maroon text-white'
                        : 'bg-gray-100 text-gray-600 hover:bg-amber-100 hover:text-amber-900'
                      }`}
                  >
                    {temple.save_temple_enabled
                      ? isHindi
                        ? '🙏 Save Temple: चालू'
                        : '🙏 Save Temple: ON'
                      : isHindi
                        ? '+ Save Temple में जोड़ें'
                        : '+ Add to Save Temple'}
                  </button>
                </div>
              </div>

              {/* Actions */}
              <div className="mt-4 pt-3 border-t border-gray-100 flex items-center justify-between gap-2">
                <button
                  onClick={() => openEdit(temple)}
                  className="flex-1 py-1.5 bg-gray-100 hover:bg-gray-200 text-gray-800 font-bold text-xs rounded-xl transition-colors flex items-center justify-center gap-1"
                >
                  <span>✏️</span>
                  <span>{isHindi ? 'संपादित करें' : 'Edit'}</span>
                </button>
                <button
                  onClick={() => setDeleteId(temple.id)}
                  className="px-3 py-1.5 bg-red-50 hover:bg-red-100 text-red-600 font-bold text-xs rounded-xl transition-colors"
                  title={isHindi ? 'हटाएं' : 'Delete'}
                >
                  🗑️
                </button>
              </div>
            </div>
          ))}
        </div>
      )}

      {/* Delete Confirmation Modal */}
      {deleteId && (
        <div className="fixed inset-0 bg-black/60 backdrop-blur-xs z-50 flex items-center justify-center p-4">
          <div className="bg-white rounded-2xl max-w-sm w-full p-5 text-center shadow-xl space-y-3">
            <span className="text-3xl">⚠️</span>
            <h4 className="font-bold text-sm text-gray-900">
              {isHindi ? 'तीर्थ हटाने की पुष्टि' : 'Confirm Temple Deletion'}
            </h4>
            <p className="text-xs text-gray-500">
              {isHindi
                ? 'क्या आप सचमुच इस तीर्थ को लाइव डेटाबेस से हटाना चाहते हैं?'
                : 'Are you sure you want to remove this sacred temple from the live database?'}
            </p>
            <div className="flex items-center justify-center gap-3 pt-2">
              <button
                onClick={() => setDeleteId(null)}
                className="px-4 py-2 border border-gray-300 rounded-xl text-xs font-semibold text-gray-700 hover:bg-gray-50"
              >
                {isHindi ? 'रद्द करें' : 'Cancel'}
              </button>
              <button
                onClick={() => handleDelete(deleteId)}
                className="px-4 py-2 bg-red-600 hover:bg-red-700 text-white rounded-xl text-xs font-bold shadow-md"
              >
                {isHindi ? 'हाँ, हटाएं' : 'Yes, Delete'}
              </button>
            </div>
          </div>
        </div>
      )}

      {/* Comprehensive Add / Edit Temple Modal */}
      {isModalOpen && (
        <div className="fixed inset-0 bg-black/60 backdrop-blur-xs z-50 flex items-center justify-center p-3 sm:p-4 overflow-y-auto">
          <div className="bg-white rounded-2xl max-w-3xl w-full p-4 sm:p-6 shadow-2xl border border-gray-200 my-4 sm:my-8 max-h-[92vh] overflow-y-auto">
            {/* Modal Header with Auto-Translate Button */}
            <div className="flex items-center justify-between pb-4 border-b border-gray-100">
              <div className="flex items-center gap-2">
                <span className="text-2xl">🛕</span>
                <div>
                  <h2 className="text-lg font-bold font-cinzel text-gray-900">
                    {selectedTemple
                      ? (isHindi ? 'तीर्थ विवरण एवं FAQ संपादित करें' : 'Edit Holy Temple Details & FAQs')
                      : (isHindi ? 'नया तीर्थ व विस्तृत विवरण जोड़ें' : 'Add New Sacred Temple & Full Details')}
                  </h2>
                  <p className="text-[11px] text-gray-500">
                    {isHindi ? 'श्री मंदिरम् एकीकृत तीर्थ विवरण, इतिहास व द्विभाषी (EN/HI) प्रबंधन' : 'Sri Mandir unified sanctum history, timings & bilingual transformation'}
                  </p>
                </div>
              </div>

              <div className="flex items-center gap-2">
                <button
                  type="button"
                  onClick={handleAutoFillHindi}
                  className="px-3 py-1.5 bg-gradient-to-r from-amber-500 to-amber-600 hover:from-amber-400 hover:to-amber-500 text-mandir-maroon-deep font-extrabold text-xs rounded-xl shadow-xs transition-all flex items-center gap-1 active:scale-95"
                  title="Auto-translate English text to natural Hindi"
                >
                  <span>✨</span>
                  <span>{isHindi ? 'हिन्दी में स्वतः भरें' : 'Auto-Fill Hindi'}</span>
                </button>
                <button
                  onClick={() => setIsModalOpen(false)}
                  className="w-8 h-8 rounded-full bg-gray-100 hover:bg-gray-200 text-gray-600 flex items-center justify-center text-sm font-bold"
                >
                  ✕
                </button>
              </div>
            </div>

            {/* Modal Navigation Tabs */}
            <div className="flex border-b border-gray-200 mt-3 text-xs font-bold">
              <button
                type="button"
                onClick={() => setModalTab('basic')}
                className={`py-2 px-4 border-b-2 transition-all ${modalTab === 'basic'
                    ? 'border-mandir-maroon text-mandir-maroon'
                    : 'border-transparent text-gray-500 hover:text-gray-800'
                  }`}
              >
                1. {isHindi ? 'बुनियादी तीर्थ विवरण' : 'Basic Sanctum Info'}
              </button>
              <button
                type="button"
                onClick={() => setModalTab('heritage')}
                className={`py-2 px-4 border-b-2 transition-all ${modalTab === 'heritage'
                    ? 'border-mandir-maroon text-mandir-maroon'
                    : 'border-transparent text-gray-500 hover:text-gray-800'
                  }`}
              >
                2. {isHindi ? 'महिमा, इतिहास व समय' : 'Heritage, Glory & Timings'}
              </button>
              <button
                type="button"
                onClick={() => setModalTab('faqs')}
                className={`py-2 px-4 border-b-2 transition-all ${modalTab === 'faqs'
                    ? 'border-mandir-maroon text-mandir-maroon'
                    : 'border-transparent text-gray-500 hover:text-gray-800'
                  }`}
              >
                3. {isHindi ? `FAQ प्रश्नोत्तरी (${formData.faqs.length})` : `FAQs (${formData.faqs.length})`}
              </button>
              <button
                type="button"
                onClick={() => setModalTab('chadhawa')}
                className={`py-2 px-4 border-b-2 transition-all flex items-center gap-1.5 ${modalTab === 'chadhawa'
                    ? 'border-mandir-maroon text-mandir-maroon'
                    : 'border-transparent text-gray-500 hover:text-gray-800'
                  }`}
              >
                <span>4.</span>
                <span>🌸</span>
                <span>
                  {isHindi
                    ? `संबद्ध चढ़ावा (${linkedChadhawaIds.length})`
                    : `Linked Chadhawa (${linkedChadhawaIds.length})`}
                </span>
              </button>
            </div>

            {errorMsg && (
              <div className="mt-4 p-3 bg-red-50 border border-red-200 rounded-xl text-red-700 text-xs font-semibold">
                ⚠️ {errorMsg}
              </div>
            )}

            <form onSubmit={handleSave} className="space-y-4 mt-4 text-xs">
              {/* TAB 1: BASIC SANCTUM INFO */}
              {modalTab === 'basic' && (
                <div className="space-y-4 animate-in fade-in duration-150">
                  <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
                    <div>
                      <label className="block text-gray-700 font-bold mb-1">
                        {isHindi ? 'मंदिर का नाम (अंग्रेज़ी) *' : 'Temple Name (English) *'}
                      </label>
                      <input
                        type="text"
                        placeholder="e.g. Shree Kashi Vishwanath Temple"
                        value={formData.name}
                        onChange={(e) => setFormData({ ...formData, name: e.target.value })}
                        className={`w-full p-2.5 bg-gray-50 border rounded-xl focus:bg-white focus:outline-none focus:ring-1 focus:ring-mandir-maroon ${formErrors.name ? 'border-red-500 bg-red-50' : 'border-gray-200'
                          }`}
                      />
                      {formErrors.name && <p className="text-[10px] text-red-600 mt-1">{formErrors.name}</p>}
                    </div>

                    <div>
                      <label className="block text-amber-900 font-bold mb-1">
                        {isHindi ? 'मंदिर का नाम (हिन्दी)' : 'Temple Name (Hindi)'}
                      </label>
                      <input
                        type="text"
                        placeholder="उदा. श्री काशी विश्वनाथ ज्योतिर्लिंग मंदिर"
                        value={formData.name_hi}
                        onChange={(e) => setFormData({ ...formData, name_hi: e.target.value })}
                        className="w-full p-2.5 bg-amber-50/40 border border-amber-200 rounded-xl focus:bg-white focus:outline-none focus:ring-1 focus:ring-mandir-maroon"
                      />
                    </div>
                  </div>

                  <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
                    <div>
                      <label className="block text-gray-700 font-bold mb-1">
                        {isHindi ? 'प्रधान देवता (अंग्रेज़ी) *' : 'Presiding Deity (English) *'}
                      </label>
                      <input
                        type="text"
                        placeholder="e.g. Lord Shiva"
                        value={formData.deity}
                        onChange={(e) => setFormData({ ...formData, deity: e.target.value })}
                        className={`w-full p-2.5 bg-gray-50 border rounded-xl focus:bg-white focus:outline-none focus:ring-1 focus:ring-mandir-maroon ${formErrors.deity ? 'border-red-500 bg-red-50' : 'border-gray-200'
                          }`}
                      />
                      {formErrors.deity && <p className="text-[10px] text-red-600 mt-1">{formErrors.deity}</p>}
                    </div>

                    <div>
                      <label className="block text-amber-900 font-bold mb-1">
                        {isHindi ? 'प्रधान देवता (हिन्दी)' : 'Presiding Deity (Hindi)'}
                      </label>
                      <input
                        type="text"
                        placeholder="उदा. भगवान शिव"
                        value={formData.deity_hi}
                        onChange={(e) => setFormData({ ...formData, deity_hi: e.target.value })}
                        className="w-full p-2.5 bg-amber-50/40 border border-amber-200 rounded-xl focus:bg-white focus:outline-none focus:ring-1 focus:ring-mandir-maroon"
                      />
                    </div>
                  </div>

                  <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
                    <div>
                      <label className="block text-gray-700 font-bold mb-1">
                        {isHindi ? 'तीर्थ नगर (English) *' : 'City (English) *'}
                      </label>
                      <input
                        type="text"
                        placeholder="e.g. Varanasi"
                        value={formData.city}
                        onChange={(e) => setFormData({ ...formData, city: e.target.value })}
                        className={`w-full p-2.5 bg-gray-50 border rounded-xl focus:bg-white focus:outline-none focus:ring-1 focus:ring-mandir-maroon ${formErrors.city ? 'border-red-500 bg-red-50' : 'border-gray-200'
                          }`}
                      />
                      {formErrors.city && <p className="text-[10px] text-red-600 mt-1">{formErrors.city}</p>}
                    </div>

                    <div>
                      <label className="block text-amber-900 font-bold mb-1">
                        {isHindi ? 'तीर्थ नगर (हिन्दी)' : 'City (Hindi)'}
                      </label>
                      <input
                        type="text"
                        placeholder="उदा. वाराणसी"
                        value={formData.city_hi}
                        onChange={(e) => setFormData({ ...formData, city_hi: e.target.value })}
                        className="w-full p-2.5 bg-amber-50/40 border border-amber-200 rounded-xl focus:bg-white focus:outline-none focus:ring-1 focus:ring-mandir-maroon"
                      />
                    </div>
                  </div>

                  <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
                    <div>
                      <label className="block text-gray-700 font-bold mb-1">
                        {isHindi ? 'राज्य (English) *' : 'State (English) *'}
                      </label>
                      <input
                        type="text"
                        placeholder="e.g. Uttar Pradesh"
                        value={formData.state}
                        onChange={(e) => setFormData({ ...formData, state: e.target.value })}
                        className={`w-full p-2.5 bg-gray-50 border rounded-xl focus:bg-white focus:outline-none focus:ring-1 focus:ring-mandir-maroon ${formErrors.state ? 'border-red-500 bg-red-50' : 'border-gray-200'
                          }`}
                      />
                      {formErrors.state && <p className="text-[10px] text-red-600 mt-1">{formErrors.state}</p>}
                    </div>

                    <div>
                      <label className="block text-amber-900 font-bold mb-1">
                        {isHindi ? 'राज्य (हिन्दी)' : 'State (Hindi)'}
                      </label>
                      <input
                        type="text"
                        placeholder="उदा. उत्तर प्रदेश"
                        value={formData.state_hi}
                        onChange={(e) => setFormData({ ...formData, state_hi: e.target.value })}
                        className="w-full p-2.5 bg-amber-50/40 border border-amber-200 rounded-xl focus:bg-white focus:outline-none focus:ring-1 focus:ring-mandir-maroon"
                      />
                    </div>
                  </div>

                  <SystemImageUpload
                    value={formData.image_url}
                    onChange={(url) => setFormData({ ...formData, image_url: url })}
                    label="Temple Photo (Upload from System)"
                    labelHi="मंदिर की पावन फोटो (सिस्टम से अपलोड करें)"
                    presets={TEMPLE_IMAGE_PRESETS}
                    required
                    error={formErrors.image_url}
                    folder="temples"
                  />

                  <div className="p-3.5 bg-amber-50/80 border border-amber-200 rounded-2xl space-y-2.5">
                    <div className="flex items-center justify-between gap-3">
                      <div>
                        <span className="font-bold text-mandir-maroon block">
                          {isHindi ? '🙏 Save Temple दान पेज पर दिखाएं' : '🙏 Show in "Save Temple" Donation Page'}
                        </span>
                        <span className="text-[11px] text-gray-600">
                          {isHindi
                            ? 'सक्रिय होने पर यह मंदिर यूज़र ऐप प्रोफ़ाइल के Save Temple सेक्शन में दान हेतु दिखेगा।'
                            : 'When enabled, this temple appears in the User App Profile → Save Temple donation section.'}
                        </span>
                      </div>
                      <input
                        type="checkbox"
                        checked={formData.save_temple_enabled}
                        onChange={(e) => setFormData({ ...formData, save_temple_enabled: e.target.checked })}
                        className="w-5 h-5 accent-mandir-maroon cursor-pointer shrink-0"
                      />
                    </div>
                    {formData.save_temple_enabled && (
                      <div>
                        <label className="block font-semibold text-gray-700 mb-1">
                          {isHindi ? 'संरक्षण / जीर्णोद्धार उद्देश्य (वैकल्पिक)' : 'Restoration / Save Temple Note (Optional)'}
                        </label>
                        <input
                          type="text"
                          value={formData.save_temple_note}
                          onChange={(e) => setFormData({ ...formData, save_temple_note: e.target.value })}
                          placeholder={isHindi ? 'उदा. प्राचीन मंदिर जीर्णोद्धार एवं नित्य पूजा सहायता' : 'e.g. Support ancient sanctum restoration & daily upkeep'}
                          className="w-full p-2 bg-white border border-amber-200 rounded-xl focus:outline-none focus:border-mandir-maroon"
                        />
                      </div>
                    )}
                  </div>
                </div>
              )}

              {/* TAB 2: HERITAGE, GLORY & TIMINGS */}
              {modalTab === 'heritage' && (
                <div className="space-y-4 animate-in fade-in duration-150">
                  {/* Descriptions */}
                  <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
                    <div>
                      <label className="block text-gray-700 font-bold mb-1">
                        {isHindi ? 'मंदिर का विवरण (अंग्रेज़ी) *' : 'Sanctum Description (English) *'}
                      </label>
                      <textarea
                        rows={3}
                        placeholder="Sacred explanation of this holy shrine and its divine presence..."
                        value={formData.description}
                        onChange={(e) => setFormData({ ...formData, description: e.target.value })}
                        className={`w-full p-2.5 bg-gray-50 border rounded-xl focus:bg-white focus:outline-none focus:ring-1 focus:ring-mandir-maroon ${formErrors.description ? 'border-red-500 bg-red-50' : 'border-gray-200'
                          }`}
                      />
                      {formErrors.description && <p className="text-[10px] text-red-600 mt-1">{formErrors.description}</p>}
                    </div>

                    <div>
                      <label className="block text-amber-900 font-bold mb-1">
                        {isHindi ? 'मंदिर का विवरण (हिन्दी)' : 'Sanctum Description (Hindi)'}
                      </label>
                      <textarea
                        rows={3}
                        placeholder="पावन तीर्थ का विस्तृत एवं प्रामाणिक हिन्दी विवरण..."
                        value={formData.description_hi}
                        onChange={(e) => setFormData({ ...formData, description_hi: e.target.value })}
                        className="w-full p-2.5 bg-amber-50/40 border border-amber-200 rounded-xl focus:bg-white focus:outline-none focus:ring-1 focus:ring-mandir-maroon"
                      />
                    </div>
                  </div>

                  {/* Puranic History & Heritage */}
                  <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
                    <div>
                      <label className="block text-gray-700 font-bold mb-1">
                        {isHindi ? 'पौराणिक इतिहास एवं सनातन धरोहर (EN)' : 'Puranic History & Heritage (EN)'}
                      </label>
                      <textarea
                        rows={3}
                        placeholder="Celebrated in Skanda Purana, restored in historical eras..."
                        value={formData.history}
                        onChange={(e) => setFormData({ ...formData, history: e.target.value })}
                        className="w-full p-2.5 bg-gray-50 border border-gray-200 rounded-xl focus:bg-white focus:outline-none focus:ring-1 focus:ring-mandir-maroon"
                      />
                    </div>

                    <div>
                      <label className="block text-amber-900 font-bold mb-1">
                        {isHindi ? 'पौराणिक इतिहास एवं सनातन धरोहर (हिन्दी)' : 'Puranic History & Heritage (Hindi)'}
                      </label>
                      <textarea
                        rows={3}
                        placeholder="स्कंद पुराण व प्राचीन सनातन ग्रंथों में वर्णित परम पावन धाम..."
                        value={formData.history_hi}
                        onChange={(e) => setFormData({ ...formData, history_hi: e.target.value })}
                        className="w-full p-2.5 bg-amber-50/40 border border-amber-200 rounded-xl focus:bg-white focus:outline-none focus:ring-1 focus:ring-mandir-maroon"
                      />
                    </div>
                  </div>

                  {/* Spiritual Significance EN + HI */}
                  <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
                    <div>
                      <label className="block text-gray-700 font-bold mb-1">
                        {isHindi ? 'आध्यात्मिक महत्व (English)' : 'Spiritual Significance (EN)'}
                      </label>
                      <textarea
                        rows={2}
                        placeholder="Why devotees visit and offer Chadava at this temple..."
                        value={formData.significance}
                        onChange={(e) => setFormData({ ...formData, significance: e.target.value })}
                        className="w-full p-2.5 bg-gray-50 border border-gray-200 rounded-xl focus:bg-white focus:outline-none focus:ring-1 focus:ring-mandir-maroon"
                      />
                    </div>

                    <div>
                      <label className="block text-amber-900 font-bold mb-1">
                        {isHindi ? 'आध्यात्मिक महत्व (हिन्दी)' : 'Spiritual Significance (Hindi)'}
                      </label>
                      <textarea
                        rows={2}
                        placeholder="इस तीर्थ में दर्शन व चढ़ावा का आध्यात्मिक महत्व..."
                        value={formData.significance_hi}
                        onChange={(e) => setFormData({ ...formData, significance_hi: e.target.value })}
                        className="w-full p-2.5 bg-amber-50/40 border border-amber-200 rounded-xl focus:bg-white focus:outline-none focus:ring-1 focus:ring-mandir-maroon"
                      />
                    </div>
                  </div>

                  {/* Timings */}
                  <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
                    <div>
                      <label className="block text-gray-700 font-bold mb-1">
                        {isHindi ? 'दर्शन समय *' : 'Darshan Timings *'}
                      </label>
                      <input
                        type="text"
                        placeholder="04:00 AM - 11:00 PM"
                        value={formData.darshan_timings}
                        onChange={(e) => setFormData({ ...formData, darshan_timings: e.target.value })}
                        className={`w-full p-2.5 bg-gray-50 border rounded-xl focus:bg-white focus:outline-none focus:ring-1 focus:ring-mandir-maroon ${formErrors.darshan_timings ? 'border-red-500 bg-red-50' : 'border-gray-200'
                          }`}
                      />
                      {formErrors.darshan_timings && <p className="text-[10px] text-red-600 mt-1">{formErrors.darshan_timings}</p>}
                    </div>

                    <div>
                      <label className="block text-gray-700 font-bold mb-1">
                        {isHindi ? 'आरती समय *' : 'Aarti Timings *'}
                      </label>
                      <input
                        type="text"
                        placeholder="Mangala: 04:00 AM | Bhog: 11:15 AM | Sandhya: 07:00 PM"
                        value={formData.aarti_timings}
                        onChange={(e) => setFormData({ ...formData, aarti_timings: e.target.value })}
                        className={`w-full p-2.5 bg-gray-50 border rounded-xl focus:bg-white focus:outline-none focus:ring-1 focus:ring-mandir-maroon ${formErrors.aarti_timings ? 'border-red-500 bg-red-50' : 'border-gray-200'
                          }`}
                      />
                      {formErrors.aarti_timings && <p className="text-[10px] text-red-600 mt-1">{formErrors.aarti_timings}</p>}
                    </div>
                  </div>
                </div>
              )}

              {/* TAB 3: FAQS EDITOR */}
              {modalTab === 'faqs' && (
                <div className="space-y-4 animate-in fade-in duration-150">
                  <div className="flex items-center justify-between pb-2 border-b border-gray-100">
                    <span className="font-bold text-gray-800">
                      {isHindi ? 'तीर्थ संबंधित अक्सर पूछे जाने वाले प्रश्न' : 'Temple FAQs & Guidelines'}
                    </span>
                    <div className="flex items-center gap-2">
                      <button
                        type="button"
                        onClick={loadDefaultFaqs}
                        className="px-2.5 py-1 bg-amber-100 hover:bg-amber-200 text-amber-900 rounded-lg text-xs font-bold"
                      >
                        {isHindi ? '⚡ डिफ़ॉल्ट FAQ लोड करें' : '⚡ Load Default FAQs'}
                      </button>
                      <button
                        type="button"
                        onClick={addFaq}
                        className="px-2.5 py-1 bg-mandir-maroon text-white rounded-lg text-xs font-bold"
                      >
                        {isHindi ? '+ नया प्रश्न जोड़ें' : '+ Add Question'}
                      </button>
                    </div>
                  </div>

                  {formData.faqs.length === 0 ? (
                    <div className="text-center py-6 bg-gray-50 rounded-xl border border-dashed border-gray-300">
                      <p className="text-gray-500 mb-2">
                        {isHindi ? 'कोई FAQ नहीं जोड़ा गया।' : 'No FAQs added for this temple yet.'}
                      </p>
                      <button
                        type="button"
                        onClick={loadDefaultFaqs}
                        className="px-3 py-1.5 bg-mandir-maroon text-white rounded-xl font-bold"
                      >
                        {isHindi ? 'डिफ़ॉल्ट 4 प्रश्न जोड़ें' : 'Load Standard 4 FAQs'}
                      </button>
                    </div>
                  ) : (
                    <div className="space-y-4 max-h-72 overflow-y-auto pr-1">
                      {formData.faqs.map((faq, idx) => (
                        <div key={idx} className="p-3 bg-gray-50 border border-gray-200 rounded-xl space-y-2 relative">
                          <button
                            type="button"
                            onClick={() => removeFaq(idx)}
                            className="absolute top-2 right-2 text-red-500 hover:text-red-700 font-bold text-xs"
                            title="Remove FAQ"
                          >
                            ✕
                          </button>
                          <span className="font-bold text-gray-700 block text-[11px]">
                            FAQ #{idx + 1}
                          </span>

                          <div className="grid grid-cols-1 sm:grid-cols-2 gap-2">
                            <input
                              type="text"
                              placeholder="Question (English)..."
                              value={faq.question}
                              onChange={(e) => updateFaq(idx, 'question', e.target.value)}
                              className="p-2 bg-white border border-gray-200 rounded-lg text-xs"
                            />
                            <input
                              type="text"
                              placeholder="प्रश्न (हिन्दी)..."
                              value={faq.question_hi || ''}
                              onChange={(e) => updateFaq(idx, 'question_hi', e.target.value)}
                              className="p-2 bg-amber-50/50 border border-amber-200 rounded-lg text-xs"
                            />
                          </div>

                          <div className="grid grid-cols-1 sm:grid-cols-2 gap-2">
                            <textarea
                              rows={2}
                              placeholder="Answer (English)..."
                              value={faq.answer}
                              onChange={(e) => updateFaq(idx, 'answer', e.target.value)}
                              className="p-2 bg-white border border-gray-200 rounded-lg text-xs"
                            />
                            <textarea
                              rows={2}
                              placeholder="उत्तर (हिन्दी)..."
                              value={faq.answer_hi || ''}
                              onChange={(e) => updateFaq(idx, 'answer_hi', e.target.value)}
                              className="p-2 bg-amber-50/50 border border-amber-200 rounded-lg text-xs"
                            />
                          </div>
                        </div>
                      ))}
                    </div>
                  )}
                </div>
              )}

              {/* TAB 4: LINKED CHADHAWA OFFERINGS */}
              {modalTab === 'chadhawa' && (
                <div className="space-y-4 animate-in fade-in duration-150">
                  <div className="bg-amber-50/70 p-3 sm:p-4 rounded-2xl border border-amber-200">
                    <h4 className="font-bold text-amber-900 text-xs flex items-center gap-1.5">
                      <span>🌸</span>
                      <span>
                        {isHindi
                          ? 'इस मंदिर से संबंधित पावन चढ़ावा अर्पण चुनें'
                          : 'Link Sacred Chadhawa Offerings to this Temple'}
                      </span>
                    </h4>
                    <p className="text-[11px] text-amber-800/90 mt-1 leading-relaxed">
                      {isHindi
                        ? 'यहाँ जो चढ़ावे चुने जाएंगे, वे सीधे भक्त वेबसाइट व ऐप पर इस मंदिर के पेज पर दिखाई देंगे। भक्त मंदिर विवरण देखते हुए तुरंत उसी मंदिर में चढ़ावा संकल्प बुक कर सकेंगे।'
                        : 'Offerings checked here will be directly linked to this temple. Devotees browsing this shrine page will be able to order these sanctum offerings immediately.'}
                    </p>
                  </div>

                  <div className="flex flex-wrap items-center justify-between gap-2 pt-1 pb-2 border-b border-gray-100">
                    <span className="text-xs font-bold text-gray-700">
                      {isHindi
                        ? `उपलब्ध चढ़ावे (${allChadhawa.length}) • इस मंदिर से संबद्ध (${linkedChadhawaIds.length})`
                        : `Available Offerings (${allChadhawa.length}) • Linked (${linkedChadhawaIds.length})`}
                    </span>
                    <div className="flex items-center gap-2">
                      <button
                        type="button"
                        onClick={() => {
                          setCustomChadhawaError(null);
                          setShowCustomChadhawaForm((v) => !v);
                        }}
                        className="px-2.5 py-1 rounded-lg bg-mandir-maroon hover:bg-mandir-maroon-dark text-white text-[11px] font-bold transition-colors"
                      >
                        {showCustomChadhawaForm
                          ? isHindi
                            ? '✕ फॉर्म बंद करें'
                            : '✕ Close'
                          : isHindi
                            ? '+ कस्टम चढ़ावा जोड़ें'
                            : '+ Add Custom Chadhawa'}
                      </button>
                      <button
                        type="button"
                        onClick={() => setLinkedChadhawaIds(allChadhawa.map((c) => c.id))}
                        className="text-[11px] font-bold text-mandir-maroon hover:underline"
                      >
                        {isHindi ? 'सभी चुनें' : 'Select All'}
                      </button>
                      <span className="text-gray-300">|</span>
                      <button
                        type="button"
                        onClick={() => setLinkedChadhawaIds([])}
                        className="text-[11px] font-bold text-gray-500 hover:text-gray-700"
                      >
                        {isHindi ? 'हटाएं' : 'Clear'}
                      </button>
                    </div>
                  </div>

                  {showCustomChadhawaForm && (
                    <div className="p-4 bg-amber-50/60 border border-amber-300 rounded-2xl space-y-3 text-xs">
                      <div className="flex items-center justify-between">
                        <h5 className="font-bold text-mandir-maroon">
                          {isHindi
                            ? 'इस मंदिर के लिए नया कस्टम चढ़ावा बनाएं'
                            : 'Create Custom Chadhawa for This Temple'}
                        </h5>
                      </div>

                      {customChadhawaError && (
                        <div className="p-2.5 bg-red-50 border border-red-200 text-red-700 rounded-xl text-[11px] font-medium">
                          {customChadhawaError}
                        </div>
                      )}

                      <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
                        <div>
                          <label className="block font-bold text-gray-700 mb-1">
                            {isHindi ? 'चढ़ावा का नाम (English) *' : 'Chadhawa Title (English) *'}
                          </label>
                          <input
                            type="text"
                            value={customChadhawa.title}
                            onChange={(e) => setCustomChadhawa({ ...customChadhawa, title: e.target.value })}
                            placeholder="e.g., Special Gold Kalash Chadhawa"
                            className="w-full p-2 bg-white border border-gray-200 rounded-xl focus:outline-none focus:border-mandir-maroon"
                          />
                        </div>
                        <div>
                          <label className="block font-bold text-amber-900 mb-1">
                            {isHindi ? 'चढ़ावा का नाम (हिन्दी)' : 'Chadhawa Title (Hindi)'}
                          </label>
                          <input
                            type="text"
                            value={customChadhawa.title_hi}
                            onChange={(e) => setCustomChadhawa({ ...customChadhawa, title_hi: e.target.value })}
                            placeholder="उदा. विशेष स्वर्ण कलश चढ़ावा"
                            className="w-full p-2 bg-white border border-amber-200 rounded-xl focus:outline-none focus:border-mandir-maroon"
                          />
                        </div>
                      </div>

                      <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
                        <div>
                          <label className="block font-bold text-gray-700 mb-1">
                            {isHindi ? 'श्रेणी' : 'Category'}
                          </label>
                          <select
                            value={customChadhawa.category}
                            onChange={(e) => setCustomChadhawa({ ...customChadhawa, category: e.target.value })}
                            className="w-full p-2 bg-white border border-gray-200 rounded-xl focus:outline-none focus:border-mandir-maroon"
                          >
                            <option value="Sacred Metals">{isHindi ? 'पावन धातु एवं छत्र' : 'Sacred Metals'}</option>
                            <option value="Special Bhog">{isHindi ? 'विशेष भोग सेवा' : 'Special Bhog'}</option>
                            <option value="Vastra Seva">{isHindi ? 'जरी वस्त्र एवं चुनरी' : 'Vastra Seva'}</option>
                            <option value="Deepam & Jyoti">{isHindi ? 'अखंड दीप सेवा' : 'Deepam & Jyoti'}</option>
                            <option value="Floral & Pushpa">{isHindi ? 'पुष्प एवं माला सेवा' : 'Floral & Pushpa'}</option>
                            <option value="Panchamrit & Abhishek">{isHindi ? 'पंचामृत अभिषेक' : 'Panchamrit & Abhishek'}</option>
                          </select>
                        </div>
                        <div>
                          <label className="block font-bold text-gray-700 mb-1">
                            {isHindi ? 'दक्षिणा / मूल्य (₹) *' : 'Price (₹) *'}
                          </label>
                          <input
                            type="number"
                            min="1"
                            value={customChadhawa.price}
                            onChange={(e) => setCustomChadhawa({ ...customChadhawa, price: e.target.value })}
                            placeholder="501"
                            className="w-full p-2 bg-white border border-gray-200 rounded-xl focus:outline-none focus:border-mandir-maroon"
                          />
                        </div>
                      </div>

                      <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
                        <div>
                          <label className="block font-bold text-gray-700 mb-1">
                            {isHindi ? 'विवरण (English) *' : 'Description (English) *'}
                          </label>
                          <textarea
                            rows={2}
                            value={customChadhawa.description}
                            onChange={(e) => setCustomChadhawa({ ...customChadhawa, description: e.target.value })}
                            placeholder="Describe this customized offering..."
                            className="w-full p-2 bg-white border border-gray-200 rounded-xl focus:outline-none focus:border-mandir-maroon"
                          />
                        </div>
                        <div>
                          <label className="block font-bold text-amber-900 mb-1">
                            {isHindi ? 'विवरण (हिन्दी)' : 'Description (Hindi)'}
                          </label>
                          <textarea
                            rows={2}
                            value={customChadhawa.description_hi}
                            onChange={(e) => setCustomChadhawa({ ...customChadhawa, description_hi: e.target.value })}
                            placeholder="चढ़ावा का संक्षिप्त विवरण..."
                            className="w-full p-2 bg-white border border-amber-200 rounded-xl focus:outline-none focus:border-mandir-maroon"
                          />
                        </div>
                      </div>

                      <SystemImageUpload
                        label={isHindi ? 'चढ़ावा फोटो *' : 'Chadhawa Image *'}
                        value={customChadhawa.image_url}
                        onChange={(url) => setCustomChadhawa({ ...customChadhawa, image_url: url })}
                        folder="chadhawa"
                      />

                      <div className="flex justify-end gap-2 pt-1">
                        <button
                          type="button"
                          onClick={() => setShowCustomChadhawaForm(false)}
                          className="px-3 py-1.5 border border-gray-300 rounded-xl font-semibold text-gray-700 bg-white"
                        >
                          {isHindi ? 'रद्द करें' : 'Cancel'}
                        </button>
                        <button
                          type="button"
                          disabled={savingCustomChadhawa}
                          onClick={handleCreateCustomChadhawa}
                          className="px-4 py-1.5 bg-mandir-maroon text-white rounded-xl font-bold disabled:opacity-50"
                        >
                          {savingCustomChadhawa
                            ? isHindi
                              ? 'जोड़ा जा रहा है...'
                              : 'Saving...'
                            : isHindi
                              ? 'सुरक्षित करें व मंदिर से जोड़ें'
                              : 'Save & Link to Temple'}
                        </button>
                      </div>
                    </div>
                  )}

                  {allChadhawa.length === 0 ? (
                    <div className="py-8 text-center text-xs text-gray-400 bg-gray-50 rounded-xl border border-dashed border-gray-200">
                      {isHindi ? 'डेटाबेस में कोई चढ़ावा सेवा नहीं मिली।' : 'No Chadhawa offerings found in database.'}
                    </div>
                  ) : (
                    <div className="grid grid-cols-1 sm:grid-cols-2 gap-3 max-h-80 overflow-y-auto pr-1">
                      {allChadhawa.map((c) => {
                        const isLinked = linkedChadhawaIds.includes(c.id);
                        return (
                          <div
                            key={c.id}
                            onClick={() => {
                              if (isLinked) {
                                setLinkedChadhawaIds(linkedChadhawaIds.filter((id) => id !== c.id));
                              } else {
                                setLinkedChadhawaIds([...linkedChadhawaIds, c.id]);
                              }
                            }}
                            className={`p-3 rounded-xl border cursor-pointer transition-all flex items-start gap-3 select-none ${isLinked
                                ? 'bg-amber-50/80 border-mandir-maroon shadow-xs'
                                : 'bg-white border-gray-200 hover:border-gray-300'
                              }`}
                          >
                            <input
                              type="checkbox"
                              checked={isLinked}
                              onChange={() => { }}
                              className="mt-1 w-4 h-4 text-mandir-maroon rounded shrink-0 pointer-events-none"
                            />

                            <div className="w-12 h-12 rounded-lg overflow-hidden bg-gray-100 shrink-0 border border-gray-200">
                              <img
                                src={c.image_url || '/images/chadhawa/chadhawa_akhand_jyoti.jpg'}
                                alt={c.title}
                                className="w-full h-full object-cover"
                              />
                            </div>

                            <div className="min-w-0 flex-1">
                              <h5 className="font-bold text-xs text-gray-900 truncate">
                                {isHindi && c.title_hi ? c.title_hi : c.title}
                              </h5>
                              <div className="flex items-center gap-2 mt-0.5">
                                <span className="text-[10px] font-bold text-mandir-maroon">
                                  ₹{c.price}
                                </span>
                                <span className="text-[10px] text-gray-400">
                                  • {c.category}
                                </span>
                              </div>
                              <span
                                className={`text-[9px] font-bold px-1.5 py-0.5 rounded-md inline-block mt-1 ${isLinked
                                    ? 'bg-emerald-100 text-emerald-800'
                                    : 'bg-gray-100 text-gray-500'
                                  }`}
                              >
                                {isLinked
                                  ? (isHindi ? '✓ इस मंदिर से संबद्ध' : '✓ Linked to this Temple')
                                  : (isHindi ? (c.temple_name ? `संबद्ध: ${c.temple_name}` : 'असंबद्ध') : (c.temple_name ? `At: ${c.temple_name}` : 'Unassigned'))}
                              </span>
                            </div>
                          </div>
                        );
                      })}
                    </div>
                  )}
                </div>
              )}

              {/* Submit & Cancel Buttons */}
              <div className="flex items-center justify-between pt-4 border-t border-gray-200">
                <div className="flex items-center gap-2">
                  <input
                    type="checkbox"
                    id="is_featured"
                    checked={formData.is_featured}
                    onChange={(e) => setFormData({ ...formData, is_featured: e.target.checked })}
                    className="w-4 h-4 text-mandir-maroon rounded"
                  />
                  <label htmlFor="is_featured" className="text-gray-700 font-bold">
                    {isHindi ? 'विशेष तीर्थ (होमपेज पर दिखाएं)' : 'Featured Temple (Show on Home)'}
                  </label>
                </div>

                <div className="flex items-center gap-2">
                  <button
                    type="button"
                    onClick={() => setIsModalOpen(false)}
                    className="px-4 py-2 border border-gray-300 rounded-xl text-gray-700 hover:bg-gray-50 font-semibold"
                  >
                    {isHindi ? 'रद्द करें' : 'Cancel'}
                  </button>
                  <button
                    type="submit"
                    disabled={isSubmitting}
                    className="px-5 py-2 bg-mandir-maroon hover:bg-mandir-maroon-dark text-white rounded-xl font-bold shadow-md disabled:opacity-50"
                  >
                    {isSubmitting
                      ? (isHindi ? 'सुरक्षित हो रहा है...' : 'Saving...')
                      : selectedTemple
                        ? (isHindi ? 'अपडेट सुरक्षित करें' : 'Update Temple')
                        : (isHindi ? 'डेटाबेस में जोड़ें' : 'Save Temple')}
                  </button>
                </div>
              </div>
            </form>
          </div>
        </div>
      )}
    </div>
  );
}
