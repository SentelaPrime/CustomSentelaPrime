--Type V
local s,id=GetID()

function s.initial_effect(c)
	--Si fuera a dejar el campo, vuelve al Deck en su lugar
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_SINGLE)
	e1:SetProperty(EFFECT_FLAG_CANNOT_DISABLE)
	e1:SetCode(EFFECT_LEAVE_FIELD_REDIRECT)
	e1:SetCondition(function(e) return e:GetHandler():IsFaceup() end)
	e1:SetValue(LOCATION_DECKSHF)
	c:RegisterEffect(e1)
	--...e Invoca 1 "Kether Type C" desde la mano o Deck
	local e2=Effect.CreateEffect(c)
	e2:SetType(EFFECT_TYPE_SINGLE+EFFECT_TYPE_CONTINUOUS)
	e2:SetProperty(EFFECT_FLAG_CANNOT_DISABLE)
	e2:SetCode(EVENT_LEAVE_FIELD)
	e2:SetCondition(s.spcon)
	e2:SetOperation(s.spop)
	c:RegisterEffect(e2)
	--Opción 1: todos pierden 1000 DEF (1 vez por turno)
	local e3=Effect.CreateEffect(c)
	e3:SetDescription(aux.Stringid(id,0))
	e3:SetCategory(CATEGORY_DEFCHANGE+CATEGORY_DESTROY)
	e3:SetType(EFFECT_TYPE_IGNITION)
	e3:SetRange(LOCATION_MZONE)
	e3:SetCost(s.allcost)
	e3:SetTarget(s.alltg)
	e3:SetOperation(s.allop)
	c:RegisterEffect(e3)
	--Opción 2: 1 objetivo pierde 500 DEF (hasta 3 veces por turno)
	local e4=Effect.CreateEffect(c)
	e4:SetDescription(aux.Stringid(id,1))
	e4:SetCategory(CATEGORY_DEFCHANGE+CATEGORY_DESTROY)
	e4:SetType(EFFECT_TYPE_IGNITION)
	e4:SetProperty(EFFECT_FLAG_CARD_TARGET)
	e4:SetRange(LOCATION_MZONE)
	e4:SetCost(s.onecost)
	e4:SetTarget(s.onetg)
	e4:SetOperation(s.oneop)
	c:RegisterEffect(e4)
end
s.listed_names={62}

--Invocación de "Kether Type C"
function s.spcon(e,tp,eg,ep,ev,re,r,rp)
	local c=e:GetHandler()
	return c:IsPreviousPosition(POS_FACEUP) and c:IsLocation(LOCATION_DECK|LOCATION_EXTRA)
end
function s.spfilter(c,e,tp)
	return c:IsCode(62) and c:IsCanBeSpecialSummoned(e,0,tp,false,false)
end
function s.spop(e,tp,eg,ep,ev,re,r,rp)
	local p=e:GetHandler():GetPreviousControler()
	if Duel.GetLocationCount(p,LOCATION_MZONE)<=0 then return end
	Duel.Hint(HINT_CARD,0,id)
	Duel.Hint(HINT_SELECTMSG,p,HINTMSG_SPSUMMON)
	local g=Duel.SelectMatchingCard(p,s.spfilter,p,LOCATION_HAND|LOCATION_DECK,0,1,1,nil,e,p)
	if #g>0 then
		Duel.SpecialSummon(g,0,p,p,false,false,POS_FACEUP)
	end
end

--Funciones comunes
--Flag id = se eligió la opción 1; flag id+1 = usos de la opción 2
function s.deffilter(c)
	return c:IsFaceup() and c:GetDefense()>0
end
function s.reducedef(c,tc,val)
	local prev=tc:GetDefense()
	local e1=Effect.CreateEffect(c)
	e1:SetType(EFFECT_TYPE_SINGLE)
	e1:SetCode(EFFECT_UPDATE_DEFENSE)
	e1:SetValue(-val)
	e1:SetReset(RESET_EVENT|RESETS_STANDARD)
	tc:RegisterEffect(e1)
	--true si su DEF quedó en 0 por este efecto
	--DEF original 0 (o "?"): cualquier dano que reciba lo deja en 0 y cuenta como golpe letal
	return val>0 and tc:GetDefense()<=0 and (prev>0 or tc:GetBaseDefense()<=0)
end

--Opción 1
function s.allcost(e,tp,eg,ep,ev,re,r,rp,chk)
	local c=e:GetHandler()
	if chk==0 then return c:GetFlagEffect(id)==0 and c:GetFlagEffect(id+1)==0 end
	c:RegisterFlagEffect(id,RESET_EVENT|RESETS_STANDARD|RESET_PHASE|PHASE_END,0,1)
end
function s.alltg(e,tp,eg,ep,ev,re,r,rp,chk)
	if chk==0 then return Duel.IsExistingMatchingCard(s.deffilter,tp,0,LOCATION_MZONE,1,nil) end
	local g=Duel.GetMatchingGroup(s.deffilter,tp,0,LOCATION_MZONE,nil)
	Duel.SetOperationInfo(0,CATEGORY_DEFCHANGE,g,#g,0,-1000)
end
function s.allop(e,tp,eg,ep,ev,re,r,rp)
	local c=e:GetHandler()
	local g=Duel.GetMatchingGroup(s.deffilter,tp,0,LOCATION_MZONE,nil)
	local dg=Group.CreateGroup()
	for tc in g:Iter() do
		if not tc:IsImmuneToEffect(e) and s.reducedef(c,tc,1000) then
			dg:AddCard(tc)
		end
	end
	if #dg>0 then
		Duel.BreakEffect()
		Duel.Destroy(dg,REASON_EFFECT)
	end
end

--Opción 2
function s.onecost(e,tp,eg,ep,ev,re,r,rp,chk)
	local c=e:GetHandler()
	if chk==0 then return c:GetFlagEffect(id)==0 and c:GetFlagEffect(id+1)<3 end
	c:RegisterFlagEffect(id+1,RESET_EVENT|RESETS_STANDARD|RESET_PHASE|PHASE_END,0,1)
end
function s.onetg(e,tp,eg,ep,ev,re,r,rp,chk,chkc)
	if chkc then return chkc:IsLocation(LOCATION_MZONE) and chkc:IsControler(1-tp) and s.deffilter(chkc) end
	if chk==0 then return Duel.IsExistingTarget(s.deffilter,tp,0,LOCATION_MZONE,1,nil) end
	Duel.Hint(HINT_SELECTMSG,tp,HINTMSG_FACEUP)
	local g=Duel.SelectTarget(tp,s.deffilter,tp,0,LOCATION_MZONE,1,1,nil)
	Duel.SetOperationInfo(0,CATEGORY_DEFCHANGE,g,1,0,-500)
end
function s.oneop(e,tp,eg,ep,ev,re,r,rp)
	local c=e:GetHandler()
	local tc=Duel.GetFirstTarget()
	if tc:IsRelateToEffect(e) and tc:IsFaceup() and not tc:IsImmuneToEffect(e)
		and s.reducedef(c,tc,500) then
		Duel.BreakEffect()
		Duel.Destroy(tc,REASON_EFFECT)
	end
end