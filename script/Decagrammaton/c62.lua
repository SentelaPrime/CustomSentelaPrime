--Type C
local s,id=GetID()

--Contador "Crowd Control"
local COUNTER_CC=0x1999

function s.initial_effect(c)
	--Permite colocar contadores CC en esta carta mientras esta en la zona de monstruos
	c:EnableCounterPermit(COUNTER_CC,LOCATION_MZONE)

	--La activacion y los efectos de esta carta no pueden ser negados
	local n1=Effect.CreateEffect(c)
	n1:SetType(EFFECT_TYPE_FIELD)
	n1:SetCode(EFFECT_CANNOT_INACTIVATE)
	n1:SetRange(LOCATION_MZONE)
	n1:SetProperty(EFFECT_FLAG_CANNOT_DISABLE)
	n1:SetValue(s.nofilter)
	c:RegisterEffect(n1)
	local n2=n1:Clone()
	n2:SetCode(EFFECT_CANNOT_DISEFFECT)
	c:RegisterEffect(n2)

	--Si fuera a dejar el campo, vuelve al Deck en su lugar
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_SINGLE)
	e1:SetProperty(EFFECT_FLAG_CANNOT_DISABLE)
	e1:SetCode(EFFECT_LEAVE_FIELD_REDIRECT)
	e1:SetCondition(function(e) return e:GetHandler():IsFaceup() end)
	e1:SetValue(LOCATION_DECKSHF)
	c:RegisterEffect(e1)
	--...e Invoca 1 "Kether Type E" desde la mano o el Deck
	local e2=Effect.CreateEffect(c)
	e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_CONTINUOUS)
	e2:SetProperty(EFFECT_FLAG_CANNOT_DISABLE)
	e2:SetCode(EVENT_LEAVE_FIELD)
	e2:SetCondition(s.leavecon)
	e2:SetOperation(s.leaveop)
	c:RegisterEffect(e2)

	--Si controlas menos de 2 "Turret Laborer": Invoca hasta controlar 2
	local e3=Effect.CreateEffect(c)
	e3:SetDescription(aux.Stringid(id,0))
	e3:SetCategory(CATEGORY_SPECIAL_SUMMON)
	e3:SetType(EFFECT_TYPE_IGNITION)
	e3:SetProperty(EFFECT_FLAG_CANNOT_DISABLE)
	e3:SetRange(LOCATION_MZONE)
	e3:SetCondition(s.turcon)
	e3:SetTarget(s.turtg)
	e3:SetOperation(s.turop)
	c:RegisterEffect(e3)

	--Una vez por turno: elige 1 casilla del oponente; -1000 DEF a esa y las adyacentes
	local e4=Effect.CreateEffect(c)
	e4:SetDescription(aux.Stringid(id,1))
	e4:SetCategory(CATEGORY_DEFCHANGE+CATEGORY_DESTROY)
	e4:SetType(EFFECT_TYPE_IGNITION)
	e4:SetProperty(EFFECT_FLAG_CANNOT_DISABLE)
	e4:SetRange(LOCATION_MZONE)
	e4:SetCountLimit(1)
	e4:SetTarget(s.zonetg)
	e4:SetOperation(s.zoneop)
	c:RegisterEffect(e4)

	--Si un efecto del oponente la selecciona: su efecto pasa a colocarle 1 contador CC
	local e5=Effect.CreateEffect(c)
	e5:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
	e5:SetProperty(EFFECT_FLAG_CANNOT_DISABLE)
	e5:SetCode(EVENT_CHAINING)
	e5:SetRange(LOCATION_MZONE)
	e5:SetCondition(s.tgcon)
	e5:SetOperation(s.tgop)
	c:RegisterEffect(e5)

	--Al final del turno oponente, si tiene 3 o mas contadores CC, remuevelos
	local e6=Effect.CreateEffect(c)
	e6:SetType(EFFECT_TYPE_FIELD+EFFECT_TYPE_CONTINUOUS)
	e6:SetProperty(EFFECT_FLAG_CANNOT_DISABLE)
	e6:SetCode(EVENT_PHASE+PHASE_END)
	e6:SetRange(LOCATION_MZONE)
	e6:SetCountLimit(1)
	e6:SetCondition(s.rmcon)
	e6:SetOperation(s.rmop)
	c:RegisterEffect(e6)

	--Con 3 o mas contadores CC: no puede declarar ataque
	local e7=Effect.CreateEffect(c)
	e7:SetType(EFFECT_TYPE_SINGLE)
	e7:SetProperty(EFFECT_FLAG_CANNOT_DISABLE)
	e7:SetCode(EFFECT_CANNOT_ATTACK_ANNOUNCE)
	e7:SetCondition(s.cccon)
	c:RegisterEffect(e7)
	--...ni activar sus efectos (de Disparo)
	local e8=Effect.CreateEffect(c)
	e8:SetType(EFFECT_TYPE_SINGLE)
	e8:SetProperty(EFFECT_FLAG_CANNOT_DISABLE)
	e8:SetCode(EFFECT_CANNOT_TRIGGER)
	e8:SetCondition(s.cccon)
	c:RegisterEffect(e8)
	--...ni activar sus efectos (Igniciones, Rapidos)
	local e9=Effect.CreateEffect(c)
	e9:SetType(EFFECT_TYPE_FIELD)
	e9:SetProperty(EFFECT_FLAG_PLAYER_TARGET+EFFECT_FLAG_CANNOT_DISABLE)
	e9:SetCode(EFFECT_CANNOT_ACTIVATE)
	e9:SetRange(LOCATION_MZONE)
	e9:SetTargetRange(1,0)
	e9:SetCondition(s.cccon)
	e9:SetValue(s.actlimit)
	c:RegisterEffect(e9)
end
s.listed_names={63,58}
s.counter_place_list={COUNTER_CC}

--No negable: aplica solo a las cadenas de esta carta
function s.nofilter(e,ct)
	local te=Duel.GetChainInfo(ct,CHAININFO_TRIGGERING_EFFECT)
	return te:GetHandler()==e:GetHandler()
end

--Salir del campo: invocar "Kether Type E"
function s.leavecon(e,tp,eg,ep,ev,re,r,rp)
	local c=e:GetHandler()
	return c:IsPreviousPosition(POS_FACEUP) and c:IsLocation(LOCATION_DECK|LOCATION_EXTRA)
end
function s.typeefilter(c,e,tp)
	return c:IsCode(63) and c:IsCanBeSpecialSummoned(e,0,tp,false,false)
end
function s.leaveop(e,tp,eg,ep,ev,re,r,rp)
	local p=e:GetHandler():GetPreviousControler()
	if Duel.GetLocationCount(p,LOCATION_MZONE)<=0 then return end
	Duel.Hint(HINT_CARD,0,id)
	Duel.Hint(HINT_SELECTMSG,p,HINTMSG_SPSUMMON)
	local g=Duel.SelectMatchingCard(p,s.typeefilter,p,LOCATION_HAND|LOCATION_DECK,0,1,1,nil,e,p)
	if #g>0 then
		Duel.SpecialSummon(g,0,p,p,false,false,POS_FACEUP)
	end
end

--"Turret Laborer"
function s.turonfield(c)
	return c:IsFaceup() and c:IsCode(58)
end
function s.turcount(tp)
	return Duel.GetMatchingGroupCount(s.turonfield,tp,LOCATION_MZONE,0,nil)
end
function s.turfilter(c,e,tp)
	return c:IsCode(58) and c:IsCanBeSpecialSummoned(e,0,tp,false,false)
end
function s.turcon(e,tp,eg,ep,ev,re,r,rp)
	return s.turcount(tp)<2
end
function s.turtg(e,tp,eg,ep,ev,re,r,rp,chk)
	local loc=LOCATION_HAND|LOCATION_DECK|LOCATION_GRAVE
	if chk==0 then
		return Duel.GetLocationCount(tp,LOCATION_MZONE)>0
			and Duel.IsExistingMatchingCard(s.turfilter,tp,loc,0,1,nil,e,tp)
	end
	Duel.SetOperationInfo(0,CATEGORY_SPECIAL_SUMMON,nil,1,tp,loc)
end
function s.turop(e,tp,eg,ep,ev,re,r,rp)
	local ft=math.min(2-s.turcount(tp),Duel.GetLocationCount(tp,LOCATION_MZONE))
	if Duel.IsPlayerAffectedByEffect(tp,CARD_BLUEEYES_SPIRIT) then ft=math.min(ft,1) end
	if ft<=0 then return end
	Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_SPSUMMON)
	local g=Duel.SelectMatchingCard(tp,s.turfilter,tp,LOCATION_HAND|LOCATION_DECK|LOCATION_GRAVE,0,1,ft,nil,e,tp)
	if #g>0 then
		Duel.SpecialSummon(g,0,tp,tp,false,false,POS_FACEUP)
	end
end

--Casilla del oponente: -1000 DEF y destruccion si queda en 0
function s.zonetg(e,tp,eg,ep,ev,re,r,rp,chk)
	if chk==0 then return true end
	local zone=Duel.SelectFieldZone(tp,1,0,LOCATION_MZONE,0)
	e:SetLabel(zone)
	Duel.SetOperationInfo(0,CATEGORY_DEFCHANGE,nil,0,1-tp,LOCATION_MZONE)
end
function s.reducedef(c,tc,val)
	local prev=tc:GetDefense()
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_SINGLE)
	e1:SetCode(EFFECT_UPDATE_DEFENSE)
	e1:SetValue(-val)
	e1:SetReset(RESET_EVENT|RESETS_STANDARD)
	tc:RegisterEffect(e1)
	--true si su DEF quedo en 0 por este efecto
	return prev>0 and tc:GetDefense()==0
end
function s.zoneop(e,tp,eg,ep,ev,re,r,rp)
	local c=e:GetHandler()
	local zone=e:GetLabel()
	--Las zonas del oponente son los bits 16 a 22 (0 a 4 = Zonas de Monstruo principales, 5-6 = Zonas de Monstruo Extra)
	local seq=-1
	for i=0,6 do
		if zone&(1<<(16+i))~=0 then seq=i end
	end
	if seq<0 then return end
	local from,to=seq,seq
	if seq<=4 then
		from=math.max(seq-1,0)
		to=math.min(seq+1,4)
	end
	local g=Group.CreateGroup()
	for i=from,to do
		local tc=Duel.GetFieldCard(1-tp,LOCATION_MZONE,i)
		if tc and tc:IsFaceup() and tc:GetDefense()>0 and not tc:IsImmuneToEffect(e) then
			g:AddCard(tc)
		end
	end
	if #g==0 then return end
	local dg=Group.CreateGroup()
	for tc in g:Iter() do
		if s.reducedef(c,tc,1000) then dg:AddCard(tc) end
	end
	if #dg>0 then
		Duel.BreakEffect()
		Duel.Destroy(dg,REASON_EFFECT)
	end
end

--Seleccionada por un efecto del oponente: el efecto pasa a colocar 1 contador CC
function s.tgcon(e,tp,eg,ep,ev,re,r,rp)
	if rp==tp or not re:IsHasProperty(EFFECT_FLAG_CARD_TARGET) then return false end
	local g=Duel.GetChainInfo(ev,CHAININFO_TARGET_CARDS)
	return g and g:IsContains(e:GetHandler())
end
function s.tgop(e,tp,eg,ep,ev,re,r,rp)
	local c=e:GetHandler()
	Duel.Hint(HINT_CARD,0,id)
	Duel.ChangeChainOperation(ev,function()
		if c:IsFaceup() and c:IsLocation(LOCATION_MZONE) then
			c:AddCounter(COUNTER_CC,1)
		end
	end)
end

--Contadores CC
function s.cccon(e)
	return e:GetHandler():GetCounter(COUNTER_CC)>=3
end
function s.rmcon(e,tp,eg,ep,ev,re,r,rp)
	return Duel.IsTurnPlayer(1-tp) and e:GetHandler():GetCounter(COUNTER_CC)>=3
end
function s.rmop(e,tp,eg,ep,ev,re,r,rp)
	local c=e:GetHandler()
	c:RemoveCounter(tp,COUNTER_CC,c:GetCounter(COUNTER_CC),REASON_EFFECT)
end
function s.actlimit(e,re,tp)
	return re:GetHandler()==e:GetHandler()
end