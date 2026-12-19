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

interface ChadhawaOffering {
  id: string;
  temple_id?: string;
  temple_name: string;
  temple_name_hi?: string;
  title: string;
  title_hi?: string;
  category: string;
  price: number;
  description: string;
  description_hi?: string;
  items_included?: string;
  items_included_hi?: string;
  significance?: string;
  significance_hi?: string;
  benefits?: string;
  benefits_hi?: string;
  image_url: string;
  is_active?: boolean;
  faqs?: FAQItem[];
}

const CHADAWA_PRESETS = [
  { label: 'Kashi Bilva Patra', url: '/images/chadhawa/chadhawa_bilva_patra.jpg' },
  { label: 'Tirupati Laddu Seva', url: '/images/chadhawa/chadhawa_tirupati_laddu.jpg' },
  { label: 'Siddhivinayak Modak Garland', url: '/images/chadhawa/chadhawa_modak_garland.jpg' },
  { label: 'Mahakal Akhand Jyoti', url: '/images/chadhawa/chadhawa_akhand_jyoti.jpg' },
  { label: 'Vaishno Devi Red Chunri', url: '/images/chadhawa/chadhawa_red_chunri.jpg' },
  { label: 'Somnath Dhwaja Seva', url: '/images/chadhawa/chadhawa_somnath_dhwaja.jpg' },
];

const CATEGORIES_DATA = [
  { en: 'Sacred Metals', hi: 'पावन धातु एवं छत्र' },
  { en: 'Special Bhog', hi: 'विशेष भोग सेवा' },
  { en: 'Vastra Seva', hi: 'जरी वस्त्र एवं चुनरी' },
  { en: 'Deepam & Jyoti', hi: 'अखंड दीप सेवा' },
  { en: 'Floral & Pushpa', hi: 'पुष्प एवं माला सेवा' },
  { en: 'Panchamrit & Abhishek', hi: 'पंचामृत अभिषेक सामग्री' },
];

const DEFAULT_CHADHAWA_FAQS: FAQItem[] = [
  {
    question: "How is the Chadhawa offered in the temple?",
    question_hi: "मंदिर के गर्भगृह में चढ़ावा कैसे अर्पित किया जाता है?",
    answer: "Our verified temple representative and authorized priests offer the consecrated items directly at the holy sanctum in your name and Gotra.",
    answer_hi: "हमारे अधिकृत तीर्थ पुरोहित गर्भगृह में मुख्य विग्रह के समक्ष आपके नाम व गोत्र का उच्चारण करते हुए पावन भेंट श्रद्धापूर्वक अर्पित करते हैं।"
  },
  {
    question: "How is the Chadhawa offering verified?",
    question_hi: "चढ़ावा अर्पण की पुष्टि कैसे होती है?",
    answer: "The temple priest records your family name and Gotra in the sanctum register and performs the sacred arpan before the presiding deity. You receive an official digital confirmation and consecrated Prasad is dispatched to your address.",
    answer_hi: "अधिकृत तीर्थ पुरोहित गर्भगृह पंजिका में आपके नाम-गोत्र को दर्ज कर विग्रह के समक्ष पावन सामग्री अर्पित करते हैं। आपको आधिकारिक डिजिटल रसीद प्राप्त होती है एवं महाप्रसाद आपके पते पर भेजा जाता है।"
  },
  {
    question: "Can I offer Chadhawa on behalf of parents or family members?",
    question_hi: "क्या मैं अपने माता-पिता या परिजनों के नाम से चढ़ावा अर्पित कर सकता हूँ?",
    answer: "Yes, you can enter the names and Gotras of your parents, spouse, or children during booking. The priest will include all of them in the sankalp.",
    answer_hi: "हाँ, आप अपने माता-पिता, जीवनसाथी या बच्चों के नाम और गोत्र जोड़ सकते हैं। पुरोहित जी सभी के नाम से संकल्प लेंगे।"
  },
  {
    question: "What prasad items will be delivered to my home?",
    question_hi: "मेरे घर पर क्या-क्या पावन प्रसाद भेजा जाएगा?",
    answer: "You will receive sanctified Dry Fruits prasad, Temple Vibhuti/Chandan, a consecrated coin, and sacred temple Raksha Sutra in protective sealed packaging.",
    answer_hi: "आपको पंचमेवा महाप्रसाद, पावन भस्म/चंदन, सिद्ध सिक्का और मंदिर का पावन रक्षा-सूत्र सुरक्षित रूप से प्राप्त होगा।"
  }
];

interface TempleOption {
  id: string;
  name: string;
  name_hi?: string;
  city?: string;
}

interface ChadavaSamagri {
  id: string;
  name: string;
  name_hi?: string;
  description: string;
  description_hi?: string;
  image_url: string;
  price: number;
  is_active: boolean;
  quantity: number;
}

interface ChadhawaEvent {
  id: string;
  title: string;
  title_hi?: string;
  occasion?: string;
  occasion_hi?: string;
  event_date?: string;
  temple_id?: string;
  temple_name: string;
  temple_name_hi?: string;
  description: string;
  description_hi?: string;
  image_url: string;
  is_active: boolean;
  linked_offering_ids: string[];
}

export default function ChadhawaPage() {
  const { isHindi } = useAdminLanguage();
  const [activeTab, setActiveTab] = useState<'events' | 'offerings' | 'samagri'>('events');
  const [eventsList, setEventsList] = useState<ChadhawaEvent[]>([]);
  const [eventsLoading, setEventsLoading] = useState(false);
  const [isEventModalOpen, setIsEventModalOpen] = useState(false);
  const [editingEvent, setEditingEvent] = useState<ChadhawaEvent | null>(null);
  const [eventSubmitting, setEventSubmitting] = useState(false);
  const [eventForm, setEventForm] = useState({
    title: '',
    title_hi: '',
    occasion: '',
    occasion_hi: '',
    event_date: '',
    temple_id: '',
    temple_name: '',
    temple_name_hi: '',
    description: '',
    description_hi: '',
    image_url: '',
    is_active: true,
    linked_offering_ids: [] as string[],
  });
  const [samagriList, setSamagriList] = useState<ChadavaSamagri[]>([]);
  const [samagriLoading, setSamagriLoading] = useState(false);
  const [isSamagriModalOpen, setIsSamagriModalOpen] = useState(false);
  const [editingSamagri, setEditingSamagri] = useState<ChadavaSamagri | null>(null);
  const [samagriSubmitting, setSamagriSubmitting] = useState(false);
  const [samagriForm, setSamagriForm] = useState({
    name: '',
    name_hi: '',
    description: '',
    description_hi: '',
    image_url: '',
    price: '',
    quantity: '10',
    is_active: true,
  });
  const [offerings, setOfferings] = useState<ChadhawaOffering[]>([]);
  const [templeList, setTempleList] = useState<TempleOption[]>([]);
  const [isLoading, setIsLoading] = useState(true);
  const [isSubmitting, setIsSubmitting] = useState(false);
  const [search, setSearch] = useState('');
  const [selectedCategory, setSelectedCategory] = useState('all');
  const [selectedOffering, setSelectedOffering] = useState<ChadhawaOffering | null>(null);
  const [isModalOpen, setIsModalOpen] = useState(false);
  const [errorMsg, setErrorMsg] = useState<string | null>(null);
  const [successToast, setSuccessToast] = useState<string | null>(null);
  const [deleteId, setDeleteId] = useState<string | null>(null);
  const [modalTab, setModalTab] = useState<'basic' | 'details' | 'faqs'>('basic');

  // Form State with bilingual & Sri Mandir full details
  const [formData, setFormData] = useState({
    title: '',
    title_hi: '',
    temple_id: '',
    temple_name: '',
    temple_name_hi: '',
    category: 'Sacred Metals',
    price: '',
    description: '',
    description_hi: '',
    items_included: '',
    items_included_hi: '',
    significance: '',
    significance_hi: '',
    benefits: '',
    benefits_hi: '',
    image_url: '',
    faqs: [] as FAQItem[],
  });

  const [formErrors, setFormErrors] = useState<Record<string, string>>({});

  useEffect(() => {
    fetchEvents();
    fetchOfferings();
    fetchTemplesList();
    fetchSamagri();
  }, []);

  const fetchEvents = async () => {
    setEventsLoading(true);
    try {
      const res = await fetch('/api/chadhawa-events');
      const json = await res.json();
      if (json.success && Array.isArray(json.data)) {
        setEventsList(json.data);
      }
    } catch (_) {
    } finally {
      setEventsLoading(false);
    }
  };

  const openAddEvent = () => {
    setEditingEvent(null);
    const firstT = templeList[0];
    setEventForm({
      title: '',
      title_hi: '',
      occasion: '',
      occasion_hi: '',
      event_date: '',
      temple_id: firstT?.id || '',
      temple_name: firstT?.name || '',
      temple_name_hi: firstT?.name_hi || '',
      description: '',
      description_hi: '',
      image_url: '',
      is_active: true,
      linked_offering_ids: [],
    });
    setErrorMsg(null);
    setIsEventModalOpen(true);
  };

  const openEditEvent = (ev: ChadhawaEvent) => {
    setEditingEvent(ev);
    const matched = templeList.find((t) => t.id === ev.temple_id || t.name === ev.temple_name);
    setEventForm({
      title: ev.title,
      title_hi: ev.title_hi || '',
      occasion: ev.occasion || '',
      occasion_hi: ev.occasion_hi || '',
      event_date: ev.event_date || '',
      temple_id: ev.temple_id || matched?.id || '',
      temple_name: ev.temple_name || matched?.name || '',
      temple_name_hi: ev.temple_name_hi || matched?.name_hi || '',
      description: ev.description || '',
      description_hi: ev.description_hi || '',
      image_url: ev.image_url || '',
      is_active: ev.is_active,
      linked_offering_ids: Array.isArray(ev.linked_offering_ids) ? ev.linked_offering_ids : [],
    });
    setErrorMsg(null);
    setIsEventModalOpen(true);
  };

  const toggleLinkedProduct = (productId: string) => {
    setEventForm((prev) => {
      const exists = prev.linked_offering_ids.includes(productId);
      return {
        ...prev,
        linked_offering_ids: exists
          ? prev.linked_offering_ids.filter((id) => id !== productId)
          : [...prev.linked_offering_ids, productId],
      };
    });
  };

  const handleSaveEvent = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!eventForm.title.trim() || !eventForm.temple_name.trim() || !eventForm.description.trim() || !eventForm.image_url.trim()) {
      setErrorMsg(
        isHindi
          ? 'इवेंट का नाम, मंदिर, विवरण और बैनर फोटो अनिवार्य हैं।'
          : 'Event title, temple, description, and banner image are required.'
      );
      return;
    }
    setEventSubmitting(true);
    setErrorMsg(null);
    try {
      const payload = {
        ...(editingEvent ? { id: editingEvent.id } : {}),
        title: eventForm.title.trim(),
        title_hi: eventForm.title_hi.trim() || undefined,
        occasion: eventForm.occasion.trim() || undefined,
        occasion_hi: eventForm.occasion_hi.trim() || undefined,
        event_date: eventForm.event_date.trim() || undefined,
        temple_id: eventForm.temple_id.trim() || undefined,
        temple_name: eventForm.temple_name.trim(),
        temple_name_hi: eventForm.temple_name_hi.trim() || undefined,
        description: eventForm.description.trim(),
        description_hi: eventForm.description_hi.trim() || undefined,
        image_url: eventForm.image_url.trim(),
        is_active: eventForm.is_active,
        linked_offering_ids: eventForm.linked_offering_ids,
      };
      const res = await fetch('/api/chadhawa-events', {
        method: editingEvent ? 'PUT' : 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify(payload),
      });
      const json = await res.json();
      if (!res.ok) throw new Error(json.error || 'Failed to save Chadhava Event');
      showToast(
        editingEvent
          ? isHindi
            ? 'चढ़ावा इवेंट अपडेट हो गया!'
            : 'Chadhava Event updated!'
          : isHindi
            ? 'नया चढ़ावा इवेंट बनाया गया!'
            : 'New Chadhava Event created!'
      );
      setIsEventModalOpen(false);
      setEditingEvent(null);
      fetchEvents();
    } catch (err: any) {
      setErrorMsg(err.message || 'Error saving event');
    } finally {
      setEventSubmitting(false);
    }
  };

  const handleToggleEventActive = async (ev: ChadhawaEvent) => {
    try {
      const res = await fetch('/api/chadhawa-events', {
        method: 'PUT',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ id: ev.id, is_active: !ev.is_active }),
      });
      if (res.ok) {
        showToast(
          !ev.is_active
            ? isHindi
              ? 'इवेंट सक्रिय किया गया'
              : 'Event marked Active'
            : isHindi
              ? 'इवेंट निष्क्रिय किया गया'
              : 'Event marked Inactive'
        );
        fetchEvents();
      }
    } catch (_) {}
  };

  const handleDeleteEvent = async (id: string) => {
    if (!confirm(isHindi ? 'क्या आप यह चढ़ावा इवेंट हटाना चाहते हैं?' : 'Delete this Chadhava Event?')) return;
    try {
      const res = await fetch(`/api/chadhawa-events?id=${encodeURIComponent(id)}`, { method: 'DELETE' });
      if (res.ok) {
        showToast(isHindi ? 'इवेंट हटा दिया गया' : 'Event deleted');
        fetchEvents();
      }
    } catch (_) {}
  };

  const fetchSamagri = async () => {
    setSamagriLoading(true);
    try {
      const res = await fetch('/api/chadhawa-samagri');
      const json = await res.json();
      if (json.success && Array.isArray(json.data)) {
        setSamagriList(json.data);
      }
    } catch (_) {
    } finally {
      setSamagriLoading(false);
    }
  };

  const openAddSamagri = () => {
    setEditingSamagri(null);
    setSamagriForm({
      name: '',
      name_hi: '',
      description: '',
      description_hi: '',
      image_url: '',
      price: '',
      quantity: '10',
      is_active: true,
    });
    setErrorMsg(null);
    setIsSamagriModalOpen(true);
  };

  const openEditSamagri = (item: ChadavaSamagri) => {
    setEditingSamagri(item);
    setSamagriForm({
      name: item.name,
      name_hi: item.name_hi || '',
      description: item.description,
      description_hi: item.description_hi || '',
      image_url: item.image_url,
      price: String(item.price),
      quantity: String(item.quantity ?? 10),
      is_active: item.is_active,
    });
    setErrorMsg(null);
    setIsSamagriModalOpen(true);
  };

  const handleSaveSamagri = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!samagriForm.name.trim() || !samagriForm.description.trim() || !samagriForm.image_url.trim() || !samagriForm.price) {
      setErrorMsg(isHindi ? 'नाम, विवरण, फोटो और मूल्य अनिवार्य हैं।' : 'Name, description, image, and price are required.');
      return;
    }
    setSamagriSubmitting(true);
    setErrorMsg(null);
    try {
      const payload = {
        ...(editingSamagri ? { id: editingSamagri.id } : {}),
        name: samagriForm.name.trim(),
        name_hi: samagriForm.name_hi.trim() || undefined,
        description: samagriForm.description.trim(),
        description_hi: samagriForm.description_hi.trim() || undefined,
        image_url: samagriForm.image_url.trim(),
        price: Number(samagriForm.price),
        quantity: Number(samagriForm.quantity) || 10,
        is_active: samagriForm.is_active,
      };
      const res = await fetch('/api/chadhawa-samagri', {
        method: editingSamagri ? 'PUT' : 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify(payload),
      });
      const json = await res.json();
      if (!res.ok) throw new Error(json.error || 'Failed to save Chadava Samagri');
      showToast(
        editingSamagri
          ? (isHindi ? 'चढ़ावा सामग्री अपडेट हो गई!' : 'Chadava Samagri updated!')
          : (isHindi ? 'नई चढ़ावा सामग्री जोड़ी गई!' : 'New Chadava Samagri added!')
      );
      setIsSamagriModalOpen(false);
      setEditingSamagri(null);
      fetchSamagri();
    } catch (err: any) {
      setErrorMsg(err.message || 'Error saving samagri');
    } finally {
      setSamagriSubmitting(false);
    }
  };

  const handleToggleSamagriActive = async (item: ChadavaSamagri) => {
    try {
      const res = await fetch('/api/chadhawa-samagri', {
        method: 'PUT',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ id: item.id, is_active: !item.is_active }),
      });
      if (res.ok) {
        showToast(
          !item.is_active
            ? (isHindi ? 'सामग्री सक्रिय की गई' : 'Samagri marked Active')
            : (isHindi ? 'सामग्री निष्क्रिय की गई' : 'Samagri marked Inactive')
        );
        fetchSamagri();
      }
    } catch (_) {}
  };

  const handleDeleteSamagri = async (id: string) => {
    if (!confirm(isHindi ? 'क्या आप इस सामग्री को हटाना चाहते हैं?' : 'Delete this Chadava Samagri?')) return;
    try {
      const res = await fetch(`/api/chadhawa-samagri?id=${id}`, { method: 'DELETE' });
      if (res.ok) {
        showToast(isHindi ? 'सामग्री हटाई गई।' : 'Samagri removed.');
        fetchSamagri();
      }
    } catch (_) {}
  };

  const fetchTemplesList = async () => {
    try {
      const { data } = await supabase.from('temples').select('id, name, name_hi, city').order('name');
      if (data && data.length > 0) {
        setTempleList(data);
      }
    } catch (_) {}
  };

  const fetchOfferings = async () => {
    setIsLoading(true);
    try {
      const res = await fetch('/api/chadhawa');
      const json = await res.json();
      if (json.success && Array.isArray(json.data) && json.data.length > 0) {
        setOfferings(json.data);
      } else {
        const { data } = await supabase.from('chadhawa_offerings').select('*').order('title');
        setOfferings((data as ChadhawaOffering[]) || []);
      }
    } catch (_) {
      const { data } = await supabase.from('chadhawa_offerings').select('*').order('title');
      setOfferings((data as ChadhawaOffering[]) || []);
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
      title_hi: prev.title_hi.trim() ? prev.title_hi : autoTranslateText(prev.title),
      temple_name_hi: prev.temple_name_hi.trim() ? prev.temple_name_hi : autoTranslateText(prev.temple_name),
      description_hi: prev.description_hi.trim() ? prev.description_hi : autoTranslateText(prev.description),
      items_included_hi: prev.items_included_hi.trim() ? prev.items_included_hi : autoTranslateText(prev.items_included),
      significance_hi: prev.significance_hi.trim() ? prev.significance_hi : autoTranslateText(prev.significance),
      benefits_hi: prev.benefits_hi.trim() ? prev.benefits_hi : autoTranslateText(prev.benefits),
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
      faqs: DEFAULT_CHADHAWA_FAQS,
    }));
    showToast(isHindi ? 'डिफ़ॉल्ट चढ़ावा FAQ लोड हो गए!' : 'Default Chadhawa FAQs loaded!');
  };

  const validateForm = () => {
    const errs: Record<string, string> = {};
    if (!formData.title.trim()) errs.title = isHindi ? 'अर्पण का नाम अनिवार्य है' : 'Offering title is required';
    if (!formData.temple_name.trim()) errs.temple_name = isHindi ? 'तीर्थ मंदिर अनिवार्य है' : 'Temple destination is required';
    if (!formData.category.trim()) errs.category = isHindi ? 'श्रेणी अनिवार्य है' : 'Category is required';
    if (!formData.price || isNaN(Number(formData.price)) || Number(formData.price) <= 0) {
      errs.price = isHindi ? 'मान्य दक्षिणा राशि (₹) आवश्यक है' : 'Valid dakshina / price (₹) is required';
    }
    if (!formData.description.trim()) errs.description = isHindi ? 'विवरण आवश्यक है' : 'Offering description is required';
    if (!formData.image_url.trim()) errs.image_url = isHindi ? 'फोटो URL आवश्यक है' : 'Offering image URL is required';
    setFormErrors(errs);
    return Object.keys(errs).length === 0;
  };

  const handleSave = async (e: React.FormEvent) => {
    e.preventDefault();
    if (!validateForm()) return;

    setIsSubmitting(true);
    setErrorMsg(null);

    const payload = {
      ...(selectedOffering ? { id: selectedOffering.id } : { id: `chadhawa_${Date.now()}` }),
      title: formData.title.trim(),
      title_hi: formData.title_hi.trim() || undefined,
      temple_id: formData.temple_id.trim() || undefined,
      temple_name: formData.temple_name.trim(),
      temple_name_hi: formData.temple_name_hi.trim() || undefined,
      category: formData.category.trim(),
      price: Number(formData.price),
      description: formData.description.trim(),
      description_hi: formData.description_hi.trim() || undefined,
      items_included: formData.items_included.trim() || undefined,
      items_included_hi: formData.items_included_hi.trim() || undefined,
      significance: formData.significance.trim() || undefined,
      significance_hi: formData.significance_hi.trim() || undefined,
      benefits: formData.benefits.trim() || undefined,
      benefits_hi: formData.benefits_hi.trim() || undefined,
      image_url: formData.image_url.trim(),
      faqs: formData.faqs,
    };

    try {
      const res = await fetch('/api/chadhawa', {
        method: selectedOffering ? 'PUT' : 'POST',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify(payload),
      });

      const json = await res.json();
      if (!res.ok) throw new Error(json.error || 'Failed to save offering');

      showToast(
        selectedOffering
          ? (isHindi ? 'चढ़ावा सेवा सफलतापूर्वक अपडेट हुई!' : 'Chadhawa seva updated successfully!')
          : (isHindi ? 'नई पावन चढ़ावा सेवा सफलतापूर्वक जोड़ी गई!' : 'New sacred Chadhawa listed successfully!')
      );
      setIsModalOpen(false);
      setSelectedOffering(null);
      fetchOfferings();
    } catch (err: any) {
      const { error: sbErr } = await supabase.from('chadhawa_offerings').upsert(payload);
      if (!sbErr) {
        showToast(isHindi ? 'चढ़ावा सेवा डेटाबेस में सुरक्षित हो गई!' : 'Chadhawa saved to database!');
        setIsModalOpen(false);
        setSelectedOffering(null);
        fetchOfferings();
      } else {
        setErrorMsg(err.message || sbErr.message || (isHindi ? 'त्रुटि उत्पन्न हुई' : 'Error saving chadhawa'));
      }
    } finally {
      setIsSubmitting(false);
    }
  };

  const toggleOfferingActive = async (offering: ChadhawaOffering) => {
    const nextActive = offering.is_active === false;
    try {
      const res = await fetch('/api/chadhawa', {
        method: 'PUT',
        headers: { 'Content-Type': 'application/json' },
        body: JSON.stringify({ id: offering.id, is_active: nextActive }),
      });
      if (res.ok) {
        setOfferings((prev) =>
          prev.map((o) => (o.id === offering.id ? { ...o, is_active: nextActive } : o))
        );
        showToast(
          nextActive
            ? isHindi ? 'चढ़ावा सक्रिय किया गया' : 'Offering enabled'
            : isHindi ? 'चढ़ावा निष्क्रिय किया गया' : 'Offering disabled'
        );
      }
    } catch (_) {
      showToast(isHindi ? 'स्थिति अपडेट विफल रहा।' : 'Failed to update status.');
    }
  };

  const handleDelete = async (id: string) => {
    try {
      const res = await fetch(`/api/chadhawa?id=${id}`, { method: 'DELETE' });
      if (!res.ok) {
        await supabase.from('chadhawa_offerings').delete().eq('id', id);
      }
      showToast(isHindi ? 'चढ़ावा सेवा हटाई गई।' : 'Offering seva removed.');
      setDeleteId(null);
      fetchOfferings();
    } catch (_) {
      await supabase.from('chadhawa_offerings').delete().eq('id', id);
      fetchOfferings();
    }
  };

  const openAdd = () => {
    setSelectedOffering(null);
    const firstT = templeList[0];
    setFormData({
      title: '',
      title_hi: '',
      temple_id: firstT?.id || '',
      temple_name: firstT?.name || '',
      temple_name_hi: firstT?.name_hi || '',
      category: 'Sacred Metals',
      price: '',
      description: '',
      description_hi: '',
      items_included: '',
      items_included_hi: '',
      significance: '',
      significance_hi: '',
      benefits: '',
      benefits_hi: '',
      image_url: '',
      faqs: [],
    });
    setFormErrors({});
    setErrorMsg(null);
    setModalTab('basic');
    setIsModalOpen(true);
  };

  const openEdit = (offering: ChadhawaOffering) => {
    setSelectedOffering(offering);
    const matched = templeList.find((t) => t.id === offering.temple_id || t.name === offering.temple_name);
    setFormData({
      title: offering.title,
      title_hi: offering.title_hi || '',
      temple_id: offering.temple_id || matched?.id || '',
      temple_name: offering.temple_name || matched?.name || '',
      temple_name_hi: offering.temple_name_hi || matched?.name_hi || '',
      category: offering.category || 'Sacred Metals',
      price: offering.price.toString(),
      description: offering.description || '',
      description_hi: offering.description_hi || '',
      items_included: offering.items_included || '',
      items_included_hi: offering.items_included_hi || '',
      significance: offering.significance || '',
      significance_hi: offering.significance_hi || '',
      benefits: offering.benefits || '',
      benefits_hi: offering.benefits_hi || '',
      image_url: offering.image_url || '',
      faqs: offering.faqs && offering.faqs.length > 0 ? offering.faqs : [],
    });
    setFormErrors({});
    setErrorMsg(null);
    setModalTab('basic');
    setIsModalOpen(true);
  };

  const filteredOfferings = offerings.filter((o) => {
    const q = search.toLowerCase();
    const matchSearch =
      o.title.toLowerCase().includes(q) ||
      (o.title_hi && o.title_hi.toLowerCase().includes(q)) ||
      o.temple_name.toLowerCase().includes(q) ||
      o.description.toLowerCase().includes(q);
    const matchCat = selectedCategory === 'all' || o.category.toLowerCase().includes(selectedCategory.toLowerCase());
    return matchSearch && matchCat;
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
            <span>🪔 {isHindi ? 'गर्भगृह चढ़ावा प्रबंधन' : 'Sanctum Chadhawa Operations'}</span>
          </div>
          <h1 className="text-xl sm:text-2xl font-bold font-cinzel text-gray-900">
            {isHindi ? 'पवित्र चढ़ावा एवं भेंट सेवा' : 'Sacred Chadhawa Offerings'}
          </h1>
          <p className="text-xs text-gray-500 mt-0.5">
            {isHindi
              ? 'प्रमुख ज्योतिर्लिंगों एवं शक्तिपीठों हेतु चढ़ावा अर्पण, समाविष्ट सामग्री व FAQ प्रबंधन'
              : 'Configure offerings, sanctum video guarantees, items included & FAQs for Jyotirlingas & Shaktipeeths'}
          </p>
        </div>

        <div className="flex flex-wrap items-center gap-2">
          <button
            onClick={() => setActiveTab('events')}
            className={`px-3.5 py-2 rounded-xl text-xs font-bold transition-all ${
              activeTab === 'events'
                ? 'bg-mandir-maroon text-white shadow-xs'
                : 'bg-purple-50 text-purple-900 border border-purple-200 hover:bg-purple-100'
            }`}
          >
            {isHindi ? 'चढ़ावा उत्सव / इवेंट' : 'Chadhava Events'} ({eventsList.length})
          </button>
          <button
            onClick={() => setActiveTab('offerings')}
            className={`px-3.5 py-2 rounded-xl text-xs font-bold transition-all ${
              activeTab === 'offerings'
                ? 'bg-mandir-maroon text-white shadow-xs'
                : 'bg-gray-100 text-gray-700 hover:bg-gray-200'
            }`}
          >
            {isHindi ? 'चढ़ावा सेवाएं' : 'Chadava Offerings'} ({offerings.length})
          </button>
          <button
            onClick={() => setActiveTab('samagri')}
            className={`px-3.5 py-2 rounded-xl text-xs font-bold transition-all ${
              activeTab === 'samagri'
                ? 'bg-amber-600 text-white shadow-xs'
                : 'bg-amber-50 text-amber-800 border border-amber-200 hover:bg-amber-100'
            }`}
          >
            {isHindi ? 'चढ़ावा सामग्री' : 'Chadava Samagri'} ({samagriList.length})
          </button>
          <button
            onClick={
              activeTab === 'events'
                ? openAddEvent
                : activeTab === 'samagri'
                  ? openAddSamagri
                  : openAdd
            }
            className="px-4 py-2.5 bg-mandir-maroon hover:bg-mandir-maroon-dark text-white font-bold text-xs rounded-xl shadow-md transition-all flex items-center justify-center gap-2 active:scale-95 shrink-0"
          >
            <span>✨</span>
            <span>
              {activeTab === 'events'
                ? isHindi
                  ? '+ नया इवेंट बनाएं'
                  : '+ Create Event'
                : activeTab === 'samagri'
                  ? isHindi
                    ? '+ सामग्री जोड़ें'
                    : '+ Add Samagri'
                  : isHindi
                    ? '+ नया चढ़ावा जोड़ें'
                    : '+ Add New Offering'}
            </span>
          </button>
        </div>
      </div>

      {activeTab === 'events' ? (
        <div className="space-y-4">
          {eventsLoading ? (
            <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 gap-4">
              {[1, 2, 3].map((i) => (
                <div key={i} className="bg-white rounded-2xl p-4 border border-gray-200 h-60 animate-pulse" />
              ))}
            </div>
          ) : eventsList.length === 0 ? (
            <div className="bg-white rounded-2xl p-12 text-center border border-gray-200 shadow-xs">
              <span className="text-4xl block mb-2">🪔</span>
              <h3 className="font-bold text-gray-800 text-sm">
                {isHindi ? 'अभी कोई चढ़ावा इवेंट नहीं बना है' : 'No Chadhava Events Created Yet'}
              </h3>
              <p className="text-xs text-gray-500 mt-1 mb-4 max-w-md mx-auto">
                {isHindi
                  ? 'श्री मंदिर की तरह, पहले विशेष पूजा/उत्सव इवेंट बनाएं और उसमें दिखने वाले चढ़ावा उत्पाद चुनें।'
                  : 'Like Sri Mandir, create sacred Chadhava Events (e.g., Somvar Special, Ekadashi, Mahashivratri) and select which offerings/samagri products appear when devotees open that event.'}
              </p>
              <button
                onClick={openAddEvent}
                className="px-4 py-2 bg-mandir-maroon text-white text-xs font-bold rounded-xl"
              >
                {isHindi ? '+ पहला इवेंट बनाएं' : '+ Create First Event'}
              </button>
            </div>
          ) : (
            <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 gap-4">
              {eventsList.map((ev) => (
                <div key={ev.id} className="bg-white rounded-2xl border border-gray-200 overflow-hidden shadow-xs flex flex-col">
                  <div className="relative h-40 bg-amber-50">
                    <img
                      src={ev.image_url || '/images/chadhawa/chadhawa_akhand_jyoti.jpg'}
                      alt={ev.title}
                      className="w-full h-full object-cover"
                    />
                    <span
                      className={`absolute top-3 right-3 px-2.5 py-1 rounded-full text-[11px] font-bold ${
                        ev.is_active ? 'bg-emerald-600 text-white' : 'bg-gray-600 text-white'
                      }`}
                    >
                      {ev.is_active ? (isHindi ? 'सक्रिय (Active)' : 'Active') : (isHindi ? 'निष्क्रिय (Inactive)' : 'Inactive')}
                    </span>
                    {(ev.occasion || ev.event_date) && (
                      <span className="absolute bottom-3 left-3 px-2.5 py-1 rounded-full text-[10px] font-bold bg-black/70 text-amber-200 backdrop-blur-xs">
                        {isHindi && ev.occasion_hi ? ev.occasion_hi : ev.occasion}
                        {ev.event_date ? ` • ${ev.event_date}` : ''}
                      </span>
                    )}
                  </div>
                  <div className="p-4 flex-1 flex flex-col">
                    <h3 className="font-bold text-sm text-gray-900">
                      {isHindi && ev.title_hi ? ev.title_hi : ev.title}
                    </h3>
                    <p className="text-[11px] font-semibold text-amber-800 mt-0.5">
                      🛕 {isHindi && ev.temple_name_hi ? ev.temple_name_hi : ev.temple_name}
                    </p>
                    <p className="text-xs text-gray-500 mt-1.5 line-clamp-2 flex-1">
                      {isHindi && ev.description_hi ? ev.description_hi : ev.description}
                    </p>
                    <div className="mt-3 pt-2.5 border-t border-gray-100 flex items-center justify-between text-xs">
                      <span className="font-bold text-mandir-maroon">
                        {ev.linked_offering_ids?.length || 0}{' '}
                        {isHindi ? 'चयनित चढ़ावा उत्पाद' : 'Linked Products'}
                      </span>
                      <div className="flex items-center gap-1.5">
                        <button
                          onClick={() => handleToggleEventActive(ev)}
                          className="px-2.5 py-1 rounded-lg text-[11px] font-semibold border border-gray-200 hover:bg-gray-50"
                        >
                          {ev.is_active ? (isHindi ? 'निष्क्रिय करें' : 'Disable') : (isHindi ? 'सक्रिय करें' : 'Enable')}
                        </button>
                        <button
                          onClick={() => openEditEvent(ev)}
                          className="px-2.5 py-1 rounded-lg text-[11px] font-semibold bg-amber-50 text-amber-900 hover:bg-amber-100"
                        >
                          {isHindi ? 'संपादित करें' : 'Edit'}
                        </button>
                        <button
                          onClick={() => handleDeleteEvent(ev.id)}
                          className="px-2.5 py-1 rounded-lg text-[11px] font-semibold bg-red-50 text-red-700 hover:bg-red-100"
                        >
                          {isHindi ? 'हटाएं' : 'Delete'}
                        </button>
                      </div>
                    </div>
                  </div>
                </div>
              ))}
            </div>
          )}
        </div>
      ) : activeTab === 'samagri' ? (
        <div className="space-y-4">
          {samagriLoading ? (
            <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 gap-4">
              {[1, 2, 3].map((i) => (
                <div key={i} className="bg-white rounded-2xl p-4 border border-gray-200 h-56 animate-pulse" />
              ))}
            </div>
          ) : samagriList.length === 0 ? (
            <div className="bg-white rounded-2xl p-12 text-center border border-gray-200 shadow-xs">
              <span className="text-4xl block mb-2">🌺</span>
              <h3 className="font-bold text-gray-800 text-sm">
                {isHindi ? 'कोई चढ़ावा सामग्री नहीं जोड़ी गई' : 'No Chadava Samagri Added Yet'}
              </h3>
              <p className="text-xs text-gray-500 mt-1 mb-4">
                {isHindi
                  ? 'यह सामग्री केवल चढ़ावा बुकिंग पेज पर भक्तों को चयन हेतु दिखेगी।'
                  : 'Items added here appear strictly on the Chadava Booking page for devotees to select.'}
              </p>
              <button
                onClick={openAddSamagri}
                className="px-4 py-2 bg-mandir-maroon text-white text-xs font-bold rounded-xl"
              >
                {isHindi ? '+ पहली सामग्री जोड़ें' : '+ Add First Samagri'}
              </button>
            </div>
          ) : (
            <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 gap-4">
              {samagriList.map((item) => (
                <div key={item.id} className="bg-white rounded-2xl border border-gray-200 overflow-hidden shadow-xs flex flex-col">
                  <div className="relative h-40 bg-amber-50">
                    <img
                      src={item.image_url || '/images/chadhawa/chadhawa_bilva_patra.jpg'}
                      alt={item.name}
                      className="w-full h-full object-cover"
                    />
                    <span
                      className={`absolute top-3 right-3 px-2.5 py-1 rounded-full text-[11px] font-bold ${
                        item.is_active ? 'bg-emerald-600 text-white' : 'bg-gray-600 text-white'
                      }`}
                    >
                      {item.is_active ? (isHindi ? 'सक्रिय (Active)' : 'Active') : (isHindi ? 'निष्क्रिय (Inactive)' : 'Inactive')}
                    </span>
                  </div>
                  <div className="p-4 flex-1 flex flex-col">
                    <div className="flex items-start justify-between gap-2">
                      <div>
                        <h3 className="font-bold text-sm text-gray-900">
                          {isHindi && item.name_hi ? item.name_hi : item.name}
                        </h3>
                        <p className="text-xs text-gray-500 mt-1 line-clamp-2">
                          {isHindi && item.description_hi ? item.description_hi : item.description}
                        </p>
                      </div>
                      <span className="text-sm font-extrabold text-mandir-maroon shrink-0">₹{item.price}</span>
                    </div>
                    <div className="mt-3 text-[11px] font-semibold text-amber-800 bg-amber-50 px-2.5 py-1 rounded-lg w-fit">
                      {isHindi ? `उपलब्ध मात्रा: ${item.quantity}` : `Available Qty: ${item.quantity}`}
                    </div>
                    <div className="mt-auto pt-3 flex items-center gap-2 border-t border-gray-100">
                      <button
                        onClick={() => handleToggleSamagriActive(item)}
                        className="px-2.5 py-1.5 text-[11px] font-bold rounded-lg border border-gray-200 hover:bg-gray-50"
                      >
                        {item.is_active ? (isHindi ? 'निष्क्रिय करें' : 'Deactivate') : (isHindi ? 'सक्रिय करें' : 'Activate')}
                      </button>
                      <button
                        onClick={() => openEditSamagri(item)}
                        className="px-2.5 py-1.5 text-[11px] font-bold rounded-lg bg-amber-50 text-amber-800 hover:bg-amber-100"
                      >
                        {isHindi ? 'संपादित करें' : 'Edit'}
                      </button>
                      <button
                        onClick={() => handleDeleteSamagri(item.id)}
                        className="px-2.5 py-1.5 text-[11px] font-bold rounded-lg bg-red-50 text-red-700 hover:bg-red-100 ml-auto"
                      >
                        {isHindi ? 'हटाएं' : 'Delete'}
                      </button>
                    </div>
                  </div>
                </div>
              ))}
            </div>
          )}
        </div>
      ) : (
        <>

      {/* Filter & Search Bar */}
      <div className="flex flex-col sm:flex-row gap-3 bg-white p-3 rounded-2xl border border-gray-200 shadow-xs">
        <div className="relative flex-1">
          <input
            type="text"
            placeholder={isHindi ? 'चढ़ावा खोजें (शीर्षक, मंदिर, विवरण)...' : 'Search offerings by title, temple, description...'}
            value={search}
            onChange={(e) => setSearch(e.target.value)}
            className="w-full pl-9 pr-3 py-2 bg-gray-50 border border-gray-200 rounded-xl text-xs focus:bg-white focus:outline-none focus:ring-1 focus:ring-mandir-maroon"
          />
          <span className="absolute left-3 top-2.5 text-gray-400 text-xs">🔍</span>
        </div>

        <select
          value={selectedCategory}
          onChange={(e) => setSelectedCategory(e.target.value)}
          className="px-3 py-2 bg-gray-50 border border-gray-200 rounded-xl text-xs font-medium focus:bg-white focus:outline-none focus:ring-1 focus:ring-mandir-maroon shrink-0"
        >
          <option value="all">{isHindi ? 'सभी श्रेणियां' : 'All Categories'}</option>
          {CATEGORIES_DATA.map((cat) => (
            <option key={cat.en} value={cat.en}>
              {isHindi ? cat.hi : cat.en}
            </option>
          ))}
        </select>
      </div>

      {/* Offerings Grid */}
      {isLoading ? (
        <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 gap-4">
          {[1, 2, 3, 4, 5, 6].map((i) => (
            <div key={i} className="bg-white rounded-2xl p-4 border border-gray-200 h-64 animate-pulse" />
          ))}
        </div>
      ) : filteredOfferings.length === 0 ? (
        <div className="bg-white rounded-2xl p-12 text-center border border-gray-200 shadow-xs">
          <span className="text-4xl block mb-2">🪔</span>
          <h3 className="font-bold text-gray-800 text-sm">
            {isHindi ? 'कोई चढ़ावा सेवा नहीं मिली' : 'No Chadhawa Offerings Found'}
          </h3>
          <p className="text-xs text-gray-500 mt-1">
            {isHindi ? 'कृपया अपनी खोज बदलें अथवा नई चढ़ावा सेवा जोड़ें।' : 'Try refining your search filter or add a new sacred offering.'}
          </p>
          <button
            onClick={openAdd}
            className="mt-4 px-4 py-2 bg-mandir-maroon text-white font-bold text-xs rounded-xl shadow-xs"
          >
            {isHindi ? '+ नया चढ़ावा जोड़ें' : '+ Add Offering'}
          </button>
        </div>
      ) : (
        <div className="grid grid-cols-1 sm:grid-cols-2 lg:grid-cols-3 gap-5">
          {filteredOfferings.map((offering) => (
            <div
              key={offering.id}
              className="bg-white rounded-2xl border border-gray-200 p-4 shadow-xs hover:shadow-md transition-all flex flex-col justify-between"
            >
              <div>
                <div className="relative h-44 w-full rounded-xl overflow-hidden bg-gray-50 mb-3 border border-gray-100">
                  <img
                    src={offering.image_url}
                    alt={offering.title}
                    className="w-full h-full object-cover transition-transform duration-300 hover:scale-105"
                  />
                  <span className="absolute top-2 left-2 bg-black/70 backdrop-blur-md text-amber-200 text-[10px] font-bold px-2 py-0.5 rounded shadow">
                    {offering.category}
                  </span>
                  <span className="absolute bottom-2 left-2 bg-white/90 text-mandir-maroon text-[10px] font-bold px-2 py-0.5 rounded shadow">
                    📍 {offering.temple_name}
                  </span>
                </div>

                <div className="flex items-start justify-between gap-2">
                  <div>
                    <h3 className="font-bold text-sm text-gray-900 line-clamp-1">
                      {isHindi && offering.title_hi ? offering.title_hi : offering.title}
                    </h3>
                    {offering.title_hi && !isHindi && (
                      <p className="text-[10px] text-amber-800 font-medium line-clamp-1">{offering.title_hi}</p>
                    )}
                  </div>
                  <span className="text-sm font-bold text-mandir-maroon shrink-0">₹{offering.price}</span>
                </div>

                <p className="text-xs text-gray-500 mt-2 line-clamp-2 leading-relaxed">
                  {isHindi && offering.description_hi ? offering.description_hi : offering.description}
                </p>

                {/* Info Badges */}
                <div className="mt-3 pt-2 border-t border-gray-100 flex flex-wrap gap-1.5 text-[10px]">
                  <span
                    className={`px-2 py-0.5 rounded-md font-bold ${
                      offering.is_active === false
                        ? 'bg-red-100 text-red-700'
                        : 'bg-emerald-50 text-emerald-800'
                    }`}
                  >
                    {offering.is_active === false
                      ? isHindi ? 'निष्क्रिय (Disabled)' : 'Disabled'
                      : isHindi ? 'सक्रिय (Enabled)' : 'Enabled'}
                  </span>
                  {offering.items_included && (
                    <span className="bg-amber-50 text-amber-900 px-2 py-0.5 rounded-md line-clamp-1">
                      📦 {isHindi ? 'सामग्री समाविष्ट' : 'Items Included'}
                    </span>
                  )}
                  {offering.faqs && offering.faqs.length > 0 && (
                    <span className="bg-emerald-50 text-emerald-800 font-bold px-2 py-0.5 rounded-md">
                      ✓ {offering.faqs.length} FAQs
                    </span>
                  )}
                </div>
              </div>

              {/* Actions */}
              <div className="mt-4 pt-3 border-t border-gray-100 flex items-center justify-between gap-2">
                <button
                  onClick={() => openEdit(offering)}
                  className="flex-1 py-1.5 bg-gray-100 hover:bg-gray-200 text-gray-800 font-bold text-xs rounded-xl transition-colors flex items-center justify-center gap-1"
                >
                  <span>✏️</span>
                  <span>{isHindi ? 'संपादित करें' : 'Edit'}</span>
                </button>
                <button
                  onClick={() => toggleOfferingActive(offering)}
                  className={`px-2.5 py-1.5 font-bold text-[11px] rounded-xl transition-colors ${
                    offering.is_active === false
                      ? 'bg-emerald-50 hover:bg-emerald-100 text-emerald-700'
                      : 'bg-amber-50 hover:bg-amber-100 text-amber-800'
                  }`}
                >
                  {offering.is_active === false
                    ? isHindi ? 'सक्रिय करें' : 'Enable'
                    : isHindi ? 'निष्क्रिय करें' : 'Disable'}
                </button>
                <button
                  onClick={() => setDeleteId(offering.id)}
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
              {isHindi ? 'चढ़ावा हटाने की पुष्टि' : 'Confirm Chadhawa Deletion'}
            </h4>
            <p className="text-xs text-gray-500">
              {isHindi
                ? 'क्या आप सचमुच इस चढ़ावा सेवा को लाइव डेटाबेस से हटाना चाहते हैं?'
                : 'Are you sure you want to remove this offering from the live database?'}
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

      {/* Comprehensive Add / Edit Chadhawa Modal */}
      {isModalOpen && (
        <div className="fixed inset-0 bg-black/60 backdrop-blur-xs z-50 flex items-center justify-center p-3 sm:p-4 overflow-y-auto">
          <div className="bg-white rounded-2xl max-w-3xl w-full p-4 sm:p-6 shadow-2xl border border-gray-200 my-4 sm:my-8 max-h-[92vh] overflow-y-auto">
            {/* Modal Header with Auto-Translate Button */}
            <div className="flex items-center justify-between pb-4 border-b border-gray-100">
              <div className="flex items-center gap-2">
                <span className="text-2xl">🪔</span>
                <div>
                  <h2 className="text-lg font-bold font-cinzel text-gray-900">
                    {selectedOffering
                      ? (isHindi ? 'चढ़ावा विवरण एवं FAQ संपादित करें' : 'Edit Sacred Chadhawa & FAQs')
                      : (isHindi ? 'नई चढ़ावा सेवा व विस्तृत विवरण जोड़ें' : 'Add New Chadhawa & Sri Mandir Details')}
                  </h2>
                  <p className="text-[11px] text-gray-500">
                    {isHindi ? 'गर्भगृह भेंट, समाविष्ट सामग्री व द्विभाषी (EN/HI) प्रबंधन' : 'Sanctum offerings, included samagri & bilingual transformation'}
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
                className={`py-2 px-4 border-b-2 transition-all ${
                  modalTab === 'basic'
                    ? 'border-mandir-maroon text-mandir-maroon'
                    : 'border-transparent text-gray-500 hover:text-gray-800'
                }`}
              >
                1. {isHindi ? 'बुनियादी व दक्षिणा' : 'Basic & Dakshina'}
              </button>
              <button
                type="button"
                onClick={() => setModalTab('details')}
                className={`py-2 px-4 border-b-2 transition-all ${
                  modalTab === 'details'
                    ? 'border-mandir-maroon text-mandir-maroon'
                    : 'border-transparent text-gray-500 hover:text-gray-800'
                }`}
              >
                2. {isHindi ? 'विस्तृत विवरण व सामग्री' : 'Full Explanation & Samagri'}
              </button>
              <button
                type="button"
                onClick={() => setModalTab('faqs')}
                className={`py-2 px-4 border-b-2 transition-all ${
                  modalTab === 'faqs'
                    ? 'border-mandir-maroon text-mandir-maroon'
                    : 'border-transparent text-gray-500 hover:text-gray-800'
                }`}
              >
                3. {isHindi ? `FAQ प्रश्नोत्तरी (${formData.faqs.length})` : `FAQs (${formData.faqs.length})`}
              </button>
            </div>

            {errorMsg && (
              <div className="mt-4 p-3 bg-red-50 border border-red-200 rounded-xl text-red-700 text-xs font-semibold">
                ⚠️ {errorMsg}
              </div>
            )}

            <form onSubmit={handleSave} className="space-y-4 mt-4 text-xs">
              {/* TAB 1: BASIC & DAKSHINA */}
              {modalTab === 'basic' && (
                <div className="space-y-4 animate-in fade-in duration-150">
                  <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
                    <div>
                      <label className="block text-gray-700 font-bold mb-1">
                        {isHindi ? 'चढ़ावे का शीर्षक (अंग्रेज़ी) *' : 'Offering Title (English) *'}
                      </label>
                      <input
                        type="text"
                        placeholder="e.g. 108 Sacred Bilva Patra Arpan"
                        value={formData.title}
                        onChange={(e) => setFormData({ ...formData, title: e.target.value })}
                        className={`w-full p-2.5 bg-gray-50 border rounded-xl focus:bg-white focus:outline-none focus:ring-1 focus:ring-mandir-maroon ${
                          formErrors.title ? 'border-red-500 bg-red-50' : 'border-gray-200'
                        }`}
                      />
                      {formErrors.title && <p className="text-[10px] text-red-600 mt-1">{formErrors.title}</p>}
                    </div>

                    <div>
                      <label className="block text-amber-900 font-bold mb-1">
                        {isHindi ? 'चढ़ावे का शीर्षक (हिन्दी)' : 'Offering Title (Hindi)'}
                      </label>
                      <input
                        type="text"
                        placeholder="उदा. 108 पावन बेलपत्र एवं भस्म अर्पण"
                        value={formData.title_hi}
                        onChange={(e) => setFormData({ ...formData, title_hi: e.target.value })}
                        className="w-full p-2.5 bg-amber-50/40 border border-amber-200 rounded-xl focus:bg-white focus:outline-none focus:ring-1 focus:ring-mandir-maroon"
                      />
                    </div>
                  </div>

                  <div className="grid grid-cols-1 sm:grid-cols-3 gap-3">
                    <div>
                      <label className="block text-gray-700 font-bold mb-1">
                        {isHindi ? 'संबद्ध तीर्थ मंदिर *' : 'Linked Temple *'}
                      </label>
                      <select
                        value={formData.temple_id || formData.temple_name}
                        onChange={(e) => {
                          const val = e.target.value;
                          const t = templeList.find((x) => x.id === val || x.name === val);
                          if (t) {
                            setFormData({
                              ...formData,
                              temple_id: t.id,
                              temple_name: t.name,
                              temple_name_hi: t.name_hi || t.name,
                            });
                          } else {
                            setFormData({ ...formData, temple_id: '', temple_name: val });
                          }
                        }}
                        className={`w-full p-2.5 bg-gray-50 border rounded-xl focus:bg-white focus:outline-none focus:ring-1 focus:ring-mandir-maroon text-xs ${
                          formErrors.temple_name ? 'border-red-500 bg-red-50' : 'border-gray-200'
                        }`}
                      >
                        <option value="">{isHindi ? '-- पावन तीर्थ मंदिर चुनें --' : '-- Select Holy Temple --'}</option>
                        {templeList.map((t) => (
                          <option key={t.id} value={t.id}>
                            🛕 {isHindi && t.name_hi ? t.name_hi : t.name} {t.city ? `(${t.city})` : ''}
                          </option>
                        ))}
                      </select>
                      {formErrors.temple_name && <p className="text-[10px] text-red-600 mt-1">{formErrors.temple_name}</p>}
                    </div>

                    <div>
                      <label className="block text-gray-700 font-bold mb-1">
                        {isHindi ? 'श्रेणी *' : 'Category *'}
                      </label>
                      <select
                        value={formData.category}
                        onChange={(e) => setFormData({ ...formData, category: e.target.value })}
                        className="w-full p-2.5 bg-gray-50 border border-gray-200 rounded-xl focus:bg-white focus:outline-none focus:ring-1 focus:ring-mandir-maroon text-xs"
                      >
                        {CATEGORIES_DATA.map((cat) => (
                          <option key={cat.en} value={cat.en}>
                            {isHindi ? cat.hi : cat.en}
                          </option>
                        ))}
                      </select>
                    </div>

                    <div>
                      <label className="block text-gray-700 font-bold mb-1">
                        {isHindi ? 'दक्षिणा राशि (₹) *' : 'Dakshina Amount (₹) *'}
                      </label>
                      <input
                        type="number"
                        min="1"
                        placeholder="501"
                        value={formData.price}
                        onChange={(e) => setFormData({ ...formData, price: e.target.value })}
                        className={`w-full p-2.5 bg-gray-50 border rounded-xl focus:bg-white focus:outline-none focus:ring-1 focus:ring-mandir-maroon ${
                          formErrors.price ? 'border-red-500 bg-red-50' : 'border-gray-200'
                        }`}
                      />
                      {formErrors.price && <p className="text-[10px] text-red-600 mt-1">{formErrors.price}</p>}
                    </div>
                  </div>

                  <SystemImageUpload
                    value={formData.image_url}
                    onChange={(url) => setFormData({ ...formData, image_url: url })}
                    label="Chadhawa Offering Photo (Upload from System)"
                    labelHi="चढ़ावा अर्पण फोटो (सिस्टम से अपलोड करें)"
                    presets={CHADAWA_PRESETS}
                    required
                    error={formErrors.image_url}
                    folder="chadhawa"
                  />
                </div>
              )}

              {/* TAB 2: FULL EXPLANATION & SAMAGRI (SRI MANDIR STYLE) */}
              {modalTab === 'details' && (
                <div className="space-y-4 animate-in fade-in duration-150">
                  {/* Descriptions */}
                  <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
                    <div>
                      <label className="block text-gray-700 font-bold mb-1">
                        {isHindi ? 'चढ़ावे का विवरण (अंग्रेज़ी) *' : 'Offering Description (English) *'}
                      </label>
                      <textarea
                        rows={3}
                        placeholder="Sacred explanation of offering this Chadhawa at the temple..."
                        value={formData.description}
                        onChange={(e) => setFormData({ ...formData, description: e.target.value })}
                        className={`w-full p-2.5 bg-gray-50 border rounded-xl focus:bg-white focus:outline-none focus:ring-1 focus:ring-mandir-maroon ${
                          formErrors.description ? 'border-red-500 bg-red-50' : 'border-gray-200'
                        }`}
                      />
                      {formErrors.description && <p className="text-[10px] text-red-600 mt-1">{formErrors.description}</p>}
                    </div>

                    <div>
                      <label className="block text-amber-900 font-bold mb-1">
                        {isHindi ? 'चढ़ावे का विवरण (हिन्दी)' : 'Offering Description (Hindi)'}
                      </label>
                      <textarea
                        rows={3}
                        placeholder="गर्भगृह में इस भेंट को अर्पित करने का पावन हिन्दी विवरण..."
                        value={formData.description_hi}
                        onChange={(e) => setFormData({ ...formData, description_hi: e.target.value })}
                        className="w-full p-2.5 bg-amber-50/40 border border-amber-200 rounded-xl focus:bg-white focus:outline-none focus:ring-1 focus:ring-mandir-maroon"
                      />
                    </div>
                  </div>

                  {/* Included Items */}
                  <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
                    <div>
                      <label className="block text-gray-700 font-bold mb-1">
                        {isHindi ? 'समाविष्ट पावन सामग्री (EN)' : 'Items Included in Offering (EN)'}
                      </label>
                      <input
                        type="text"
                        placeholder="Panchamrit, Bilva Patra, Silk Chunri, Pure Silver Coin, Bhasma & Dry Fruits"
                        value={formData.items_included}
                        onChange={(e) => setFormData({ ...formData, items_included: e.target.value })}
                        className="w-full p-2.5 bg-gray-50 border border-gray-200 rounded-xl focus:bg-white focus:outline-none focus:ring-1 focus:ring-mandir-maroon"
                      />
                    </div>

                    <div>
                      <label className="block text-amber-900 font-bold mb-1">
                        {isHindi ? 'समाविष्ट पावन सामग्री (हिन्दी)' : 'Items Included in Offering (Hindi)'}
                      </label>
                      <input
                        type="text"
                        placeholder="पंचामृत, पावन बेलपत्र, जरी चुनरी, शुद्ध चांदी का सिक्का, भस्म एवं पंचमेवा"
                        value={formData.items_included_hi}
                        onChange={(e) => setFormData({ ...formData, items_included_hi: e.target.value })}
                        className="w-full p-2.5 bg-amber-50/40 border border-amber-200 rounded-xl focus:bg-white focus:outline-none focus:ring-1 focus:ring-mandir-maroon"
                      />
                    </div>
                  </div>

                  {/* Spiritual Significance & Benefits */}
                  <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
                    <div>
                      <label className="block text-gray-700 font-bold mb-1">
                        {isHindi ? 'आध्यात्मिक महत्व व महिमा (EN)' : 'Spiritual Significance & Fruits (EN)'}
                      </label>
                      <textarea
                        rows={3}
                        placeholder="Brings divine peace, eliminates planetary doshas and invokes the deity's blessings..."
                        value={formData.significance}
                        onChange={(e) => setFormData({ ...formData, significance: e.target.value })}
                        className="w-full p-2.5 bg-gray-50 border border-gray-200 rounded-xl focus:bg-white focus:outline-none focus:ring-1 focus:ring-mandir-maroon"
                      />
                    </div>

                    <div>
                      <label className="block text-amber-900 font-bold mb-1">
                        {isHindi ? 'आध्यात्मिक महत्व व महिमा (हिन्दी)' : 'Spiritual Significance & Fruits (Hindi)'}
                      </label>
                      <textarea
                        rows={3}
                        placeholder="गर्भगृह में अर्पण से समस्त विघ्न-बाधाओं का शमन और मनोवांछित फल की प्राप्ति..."
                        value={formData.significance_hi}
                        onChange={(e) => setFormData({ ...formData, significance_hi: e.target.value })}
                        className="w-full p-2.5 bg-amber-50/40 border border-amber-200 rounded-xl focus:bg-white focus:outline-none focus:ring-1 focus:ring-mandir-maroon"
                      />
                    </div>
                  </div>
                </div>
              )}

              {/* TAB 3: FAQS EDITOR */}
              {modalTab === 'faqs' && (
                <div className="space-y-4 animate-in fade-in duration-150">
                  <div className="flex items-center justify-between pb-2 border-b border-gray-100">
                    <span className="font-bold text-gray-800">
                      {isHindi ? 'चढ़ावा संबंधित अक्सर पूछे जाने वाले प्रश्न' : 'Chadhawa FAQs & Guidelines'}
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
                        {isHindi ? 'कोई FAQ नहीं जोड़ा गया।' : 'No FAQs added for this offering yet.'}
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

              {/* Submit & Cancel Buttons */}
              <div className="flex items-center justify-end gap-2 pt-4 border-t border-gray-200">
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
                    : selectedOffering
                    ? (isHindi ? 'अपडेट सुरक्षित करें' : 'Update Offering')
                    : (isHindi ? 'डेटाबेस में जोड़ें' : 'Save Offering')}
                </button>
              </div>
            </form>
          </div>
        </div>
      )}
        </>
      )}

      {/* Chadava Samagri Add/Edit Modal */}
      {isSamagriModalOpen && (
        <div className="fixed inset-0 z-50 bg-black/50 backdrop-blur-xs flex items-center justify-center p-4">
          <div className="bg-white rounded-2xl max-w-lg w-full max-h-[90vh] overflow-y-auto p-6 shadow-2xl space-y-4">
            <div className="flex items-center justify-between border-b border-gray-100 pb-3">
              <h2 className="text-lg font-bold text-gray-900">
                {editingSamagri
                  ? (isHindi ? 'चढ़ावा सामग्री संपादित करें' : 'Edit Chadava Samagri')
                  : (isHindi ? 'नई चढ़ावा सामग्री जोड़ें' : 'Add Chadava Samagri')}
              </h2>
              <button
                onClick={() => setIsSamagriModalOpen(false)}
                className="text-gray-400 hover:text-gray-600 text-lg font-bold"
              >
                ✕
              </button>
            </div>

            {errorMsg && (
              <div className="p-3 bg-red-50 border border-red-200 text-red-700 text-xs font-semibold rounded-xl">
                {errorMsg}
              </div>
            )}

            <form onSubmit={handleSaveSamagri} className="space-y-3 text-xs">
              <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
                <div>
                  <label className="block font-bold text-gray-700 mb-1">
                    {isHindi ? 'सामग्री का नाम (English) *' : 'Samagri Name *'}
                  </label>
                  <input
                    type="text"
                    required
                    value={samagriForm.name}
                    onChange={(e) => setSamagriForm({ ...samagriForm, name: e.target.value })}
                    placeholder="e.g. Pure Cow Ghee Diya"
                    className="w-full px-3 py-2 border border-gray-300 rounded-xl"
                  />
                </div>
                <div>
                  <label className="block font-bold text-gray-700 mb-1">
                    {isHindi ? 'सामग्री का नाम (हिन्दी)' : 'Samagri Name (Hindi)'}
                  </label>
                  <input
                    type="text"
                    value={samagriForm.name_hi}
                    onChange={(e) => setSamagriForm({ ...samagriForm, name_hi: e.target.value })}
                    placeholder="उदा. शुद्ध देसी घी दीपक"
                    className="w-full px-3 py-2 border border-gray-300 rounded-xl"
                  />
                </div>
              </div>

              <div>
                <label className="block font-bold text-gray-700 mb-1">
                  {isHindi ? 'विवरण (Description) *' : 'Description *'}
                </label>
                <textarea
                  required
                  rows={2}
                  value={samagriForm.description}
                  onChange={(e) => setSamagriForm({ ...samagriForm, description: e.target.value })}
                  placeholder="Describe the sacred samagri item..."
                  className="w-full px-3 py-2 border border-gray-300 rounded-xl"
                />
              </div>

              <div>
                <label className="block font-bold text-gray-700 mb-1">
                  {isHindi ? 'विवरण (हिन्दी)' : 'Description (Hindi)'}
                </label>
                <textarea
                  rows={2}
                  value={samagriForm.description_hi}
                  onChange={(e) => setSamagriForm({ ...samagriForm, description_hi: e.target.value })}
                  placeholder="सामग्री का हिन्दी विवरण..."
                  className="w-full px-3 py-2 border border-gray-300 rounded-xl"
                />
              </div>

              <div className="grid grid-cols-2 gap-3">
                <div>
                  <label className="block font-bold text-gray-700 mb-1">
                    {isHindi ? 'मूल्य (₹) *' : 'Price (₹) *'}
                  </label>
                  <input
                    type="number"
                    min="1"
                    required
                    value={samagriForm.price}
                    onChange={(e) => setSamagriForm({ ...samagriForm, price: e.target.value })}
                    placeholder="101"
                    className="w-full px-3 py-2 border border-gray-300 rounded-xl"
                  />
                </div>
                <div>
                  <label className="block font-bold text-gray-700 mb-1">
                    {isHindi ? 'अधिकतम / उपलब्ध मात्रा' : 'Quantity (Available / Max)'}
                  </label>
                  <input
                    type="number"
                    min="1"
                    value={samagriForm.quantity}
                    onChange={(e) => setSamagriForm({ ...samagriForm, quantity: e.target.value })}
                    placeholder="10"
                    className="w-full px-3 py-2 border border-gray-300 rounded-xl"
                  />
                </div>
              </div>

              <div>
                <SystemImageUpload
                  label={isHindi ? 'सामग्री फोटो (Image) *' : 'Samagri Image *'}
                  value={samagriForm.image_url}
                  onChange={(url) => setSamagriForm({ ...samagriForm, image_url: url })}
                />
              </div>

              <div className="flex items-center justify-between p-3 bg-amber-50 rounded-xl border border-amber-200">
                <div>
                  <span className="font-bold text-gray-800 block">
                    {isHindi ? 'उपलब्धता (Active / Inactive)' : 'Availability (Active / Inactive)'}
                  </span>
                  <span className="text-[11px] text-gray-500">
                    {isHindi ? 'केवल सक्रिय सामग्री चढ़ावा बुकिंग पेज पर दिखेगी' : 'Only Active items appear on Chadava Booking page'}
                  </span>
                </div>
                <input
                  type="checkbox"
                  checked={samagriForm.is_active}
                  onChange={(e) => setSamagriForm({ ...samagriForm, is_active: e.target.checked })}
                  className="w-5 h-5 accent-mandir-maroon cursor-pointer"
                />
              </div>

              <div className="flex justify-end gap-2 pt-3 border-t border-gray-100">
                <button
                  type="button"
                  onClick={() => setIsSamagriModalOpen(false)}
                  className="px-4 py-2 border border-gray-300 rounded-xl font-semibold text-gray-700"
                >
                  {isHindi ? 'रद्द करें' : 'Cancel'}
                </button>
                <button
                  type="submit"
                  disabled={samagriSubmitting}
                  className="px-5 py-2 bg-mandir-maroon text-white rounded-xl font-bold disabled:opacity-50"
                >
                  {samagriSubmitting
                    ? (isHindi ? 'सुरक्षित हो रहा है...' : 'Saving...')
                    : editingSamagri
                    ? (isHindi ? 'अपडेट करें' : 'Update Samagri')
                    : (isHindi ? 'सामग्री जोड़ें' : 'Save Samagri')}
                </button>
              </div>
            </form>
          </div>
        </div>
      )}

      {/* Create / Edit Chadhava Event Modal */}
      {isEventModalOpen && (
        <div className="fixed inset-0 z-50 bg-black/50 backdrop-blur-xs flex items-center justify-center p-4">
          <div className="bg-white rounded-2xl max-w-2xl w-full max-h-[90vh] overflow-y-auto shadow-2xl border border-gray-200">
            <div className="p-5 border-b border-gray-100 flex items-center justify-between sticky top-0 bg-white z-10">
              <div>
                <h2 className="font-bold text-base font-cinzel text-gray-900">
                  {editingEvent
                    ? isHindi
                      ? 'चढ़ावा इवेंट संपादित करें'
                      : 'Edit Chadhava Event'
                    : isHindi
                      ? 'नया चढ़ावा इवेंट बनाएं'
                      : 'Create Chadhava Event'}
                </h2>
                <p className="text-[11px] text-gray-500">
                  {isHindi
                    ? 'इवेंट चुनने पर भक्तों को केवल इसमें जोड़े गए चढ़ावा उत्पाद दिखेंगे।'
                    : 'When devotees click this event, they see the Chadhava products selected below.'}
                </p>
              </div>
              <button
                type="button"
                onClick={() => setIsEventModalOpen(false)}
                className="p-1.5 rounded-lg text-gray-400 hover:bg-gray-100"
              >
                ✕
              </button>
            </div>

            <form onSubmit={handleSaveEvent} className="p-5 space-y-4 text-xs">
              {errorMsg && (
                <div className="p-3 bg-red-50 border border-red-200 text-red-700 rounded-xl font-medium">
                  {errorMsg}
                </div>
              )}

              <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
                <div>
                  <label className="block font-bold text-gray-700 mb-1">
                    {isHindi ? 'इवेंट का नाम (English) *' : 'Event Title (English) *'}
                  </label>
                  <input
                    type="text"
                    required
                    value={eventForm.title}
                    onChange={(e) => setEventForm({ ...eventForm, title: e.target.value })}
                    placeholder="e.g., Somvar Mahakal Special Chadhava"
                    className="w-full px-3 py-2 border border-gray-300 rounded-xl focus:outline-none focus:border-amber-500"
                  />
                </div>
                <div>
                  <div className="flex items-center justify-between mb-1">
                    <label className="font-bold text-gray-700">
                      {isHindi ? 'इवेंट का नाम (हिन्दी)' : 'Event Title (Hindi)'}
                    </label>
                    <button
                      type="button"
                      onClick={() => {
                        if (eventForm.title) {
                          setEventForm((p) => ({ ...p, title_hi: autoTranslateText(p.title) }));
                        }
                      }}
                      className="text-[10px] text-amber-700 font-bold hover:underline"
                    >
                      Auto-Translate
                    </button>
                  </div>
                  <input
                    type="text"
                    value={eventForm.title_hi}
                    onChange={(e) => setEventForm({ ...eventForm, title_hi: e.target.value })}
                    placeholder="उदा. सोमवार महाकाल विशेष चढ़ावा"
                    className="w-full px-3 py-2 border border-gray-300 rounded-xl focus:outline-none focus:border-amber-500"
                  />
                </div>
              </div>

              <div className="grid grid-cols-1 sm:grid-cols-3 gap-3">
                <div>
                  <label className="block font-bold text-gray-700 mb-1">
                    {isHindi ? 'अवसर / पूजा टैग (EN)' : 'Occasion / Tag (EN)'}
                  </label>
                  <input
                    type="text"
                    value={eventForm.occasion}
                    onChange={(e) => setEventForm({ ...eventForm, occasion: e.target.value })}
                    placeholder="e.g., Ekadashi Special"
                    className="w-full px-3 py-2 border border-gray-300 rounded-xl focus:outline-none focus:border-amber-500"
                  />
                </div>
                <div>
                  <label className="block font-bold text-gray-700 mb-1">
                    {isHindi ? 'अवसर टैग (हिन्दी)' : 'Occasion Tag (HI)'}
                  </label>
                  <input
                    type="text"
                    value={eventForm.occasion_hi}
                    onChange={(e) => setEventForm({ ...eventForm, occasion_hi: e.target.value })}
                    placeholder="उदा. एकादशी विशेष"
                    className="w-full px-3 py-2 border border-gray-300 rounded-xl focus:outline-none focus:border-amber-500"
                  />
                </div>
                <div>
                  <label className="block font-bold text-gray-700 mb-1">
                    {isHindi ? 'तिथि / दिन' : 'Event Date / Day'}
                  </label>
                  <input
                    type="text"
                    value={eventForm.event_date}
                    onChange={(e) => setEventForm({ ...eventForm, event_date: e.target.value })}
                    placeholder="e.g., Every Monday / 26 Feb"
                    className="w-full px-3 py-2 border border-gray-300 rounded-xl focus:outline-none focus:border-amber-500"
                  />
                </div>
              </div>

              <div>
                <label className="block font-bold text-gray-700 mb-1">
                  {isHindi ? 'मंदिर चुनें *' : 'Select Temple *'}
                </label>
                <select
                  value={eventForm.temple_id || eventForm.temple_name}
                  onChange={(e) => {
                    const selected = templeList.find(
                      (t) => t.id === e.target.value || t.name === e.target.value
                    );
                    if (selected) {
                      setEventForm({
                        ...eventForm,
                        temple_id: selected.id,
                        temple_name: selected.name,
                        temple_name_hi: selected.name_hi || '',
                      });
                    }
                  }}
                  className="w-full px-3 py-2 border border-gray-300 rounded-xl focus:outline-none focus:border-amber-500 bg-white"
                >
                  <option value="">{isHindi ? '-- मंदिर चुनें --' : '-- Select Temple --'}</option>
                  {templeList.map((t) => (
                    <option key={t.id} value={t.id}>
                      {isHindi && t.name_hi ? `${t.name_hi} (${t.name})` : t.name}
                    </option>
                  ))}
                </select>
              </div>

              <div>
                <SystemImageUpload
                  label={isHindi ? 'इवेंट बैनर फोटो (989x553) *' : 'Event Banner Image (989x553) *'}
                  value={eventForm.image_url}
                  onChange={(url) => setEventForm({ ...eventForm, image_url: url })}
                />
              </div>

              <div className="grid grid-cols-1 sm:grid-cols-2 gap-3">
                <div>
                  <label className="block font-bold text-gray-700 mb-1">
                    {isHindi ? 'विवरण (English) *' : 'Description (English) *'}
                  </label>
                  <textarea
                    rows={3}
                    required
                    value={eventForm.description}
                    onChange={(e) => setEventForm({ ...eventForm, description: e.target.value })}
                    placeholder="Describe this sacred Chadhava event..."
                    className="w-full px-3 py-2 border border-gray-300 rounded-xl focus:outline-none focus:border-amber-500"
                  />
                </div>
                <div>
                  <label className="block font-bold text-gray-700 mb-1">
                    {isHindi ? 'विवरण (हिन्दी)' : 'Description (Hindi)'}
                  </label>
                  <textarea
                    rows={3}
                    value={eventForm.description_hi}
                    onChange={(e) => setEventForm({ ...eventForm, description_hi: e.target.value })}
                    placeholder="इस पावन चढ़ावा उत्सव का विवरण लिखें..."
                    className="w-full px-3 py-2 border border-gray-300 rounded-xl focus:outline-none focus:border-amber-500"
                  />
                </div>
              </div>

              {/* Product / Offering Selection Checklist */}
              <div className="border border-amber-200 rounded-xl p-3.5 bg-amber-50/40 space-y-2.5">
                <div className="flex items-center justify-between">
                  <div>
                    <span className="font-bold text-gray-900 block">
                      {isHindi
                        ? 'इस इवेंट में दिखने वाले चढ़ावा उत्पाद चुनें'
                        : 'Select Chadhava Products Listed in This Event'}
                    </span>
                    <span className="text-[11px] text-gray-500">
                      {isHindi
                        ? `${eventForm.linked_offering_ids.length} उत्पाद चयनित`
                        : `${eventForm.linked_offering_ids.length} products selected`}
                    </span>
                  </div>
                </div>

                <div className="max-h-52 overflow-y-auto space-y-1.5 pr-1">
                  {offerings.map((o) => {
                    const checked = eventForm.linked_offering_ids.includes(o.id);
                    return (
                      <label
                        key={o.id}
                        className={`flex items-center justify-between gap-2 p-2 rounded-lg border cursor-pointer transition-colors ${
                          checked ? 'bg-amber-100/70 border-amber-400' : 'bg-white border-gray-200 hover:bg-gray-50'
                        }`}
                      >
                        <div className="flex items-center gap-2.5 min-w-0">
                          <input
                            type="checkbox"
                            checked={checked}
                            onChange={() => toggleLinkedProduct(o.id)}
                            className="w-4 h-4 accent-mandir-maroon shrink-0"
                          />
                          <img
                            src={o.image_url || '/images/chadhawa/chadhawa_bilva_patra.jpg'}
                            alt={o.title}
                            className="w-8 h-8 rounded object-cover shrink-0"
                          />
                          <div className="min-w-0">
                            <p className="font-bold text-gray-800 truncate">
                              {isHindi && o.title_hi ? o.title_hi : o.title}
                            </p>
                            <p className="text-[10px] text-gray-500 truncate">
                              {isHindi ? 'चढ़ावा सेवा' : 'Offering'} • {o.temple_name}
                            </p>
                          </div>
                        </div>
                        <span className="font-bold text-mandir-maroon shrink-0">₹{o.price}</span>
                      </label>
                    );
                  })}

                  {samagriList.map((s) => {
                    const checked = eventForm.linked_offering_ids.includes(s.id);
                    return (
                      <label
                        key={s.id}
                        className={`flex items-center justify-between gap-2 p-2 rounded-lg border cursor-pointer transition-colors ${
                          checked ? 'bg-amber-100/70 border-amber-400' : 'bg-white border-gray-200 hover:bg-gray-50'
                        }`}
                      >
                        <div className="flex items-center gap-2.5 min-w-0">
                          <input
                            type="checkbox"
                            checked={checked}
                            onChange={() => toggleLinkedProduct(s.id)}
                            className="w-4 h-4 accent-mandir-maroon shrink-0"
                          />
                          <img
                            src={s.image_url || '/images/chadhawa/chadhawa_bilva_patra.jpg'}
                            alt={s.name}
                            className="w-8 h-8 rounded object-cover shrink-0"
                          />
                          <div className="min-w-0">
                            <p className="font-bold text-gray-800 truncate">
                              {isHindi && s.name_hi ? s.name_hi : s.name}
                            </p>
                            <p className="text-[10px] text-amber-700 truncate">
                              {isHindi ? 'चढ़ावा सामग्री' : 'Chadava Samagri'}
                            </p>
                          </div>
                        </div>
                        <span className="font-bold text-mandir-maroon shrink-0">₹{s.price}</span>
                      </label>
                    );
                  })}
                </div>
              </div>

              <div className="flex items-center justify-between p-3 bg-amber-50 rounded-xl border border-amber-200">
                <div>
                  <span className="font-bold text-gray-800 block">
                    {isHindi ? 'इवेंट स्थिति (Active / Inactive)' : 'Event Visibility (Active / Inactive)'}
                  </span>
                  <span className="text-[11px] text-gray-500">
                    {isHindi ? 'केवल सक्रिय इवेंट ऐप व वेबसाइट पर दिखेंगे' : 'Only Active events appear on website & app'}
                  </span>
                </div>
                <input
                  type="checkbox"
                  checked={eventForm.is_active}
                  onChange={(e) => setEventForm({ ...eventForm, is_active: e.target.checked })}
                  className="w-5 h-5 accent-mandir-maroon cursor-pointer"
                />
              </div>

              <div className="flex justify-end gap-2 pt-3 border-t border-gray-100">
                <button
                  type="button"
                  onClick={() => setIsEventModalOpen(false)}
                  className="px-4 py-2 border border-gray-300 rounded-xl font-semibold text-gray-700"
                >
                  {isHindi ? 'रद्द करें' : 'Cancel'}
                </button>
                <button
                  type="submit"
                  disabled={eventSubmitting}
                  className="px-5 py-2 bg-mandir-maroon text-white rounded-xl font-bold disabled:opacity-50"
                >
                  {eventSubmitting
                    ? isHindi
                      ? 'सुरक्षित हो रहा है...'
                      : 'Saving...'
                    : editingEvent
                      ? isHindi
                        ? 'इवेंट अपडेट करें'
                        : 'Update Event'
                      : isHindi
                        ? 'इवेंट बनाएं'
                        : 'Create Event'}
                </button>
              </div>
            </form>
          </div>
        </div>
      )}
    </div>
  );
}
