import { createSearch, decodeHtmlEntities } from 'common/string';
import { useState } from 'react';

import { useBackend } from '../backend';
import { Box, Button, Icon, Input, NoticeBox, Section, Stack, Tooltip } from '../components';
import { formatMoney } from '../format';
import { Window } from '../layouts';

const MAX_SEARCH_RESULTS = 25;

export const Uplink = () => {
  const { act, data } = useBackend();
  const {
    theme,
    telecrystals,
    currencySymbol,
    reputationProfile,
  } = data;
  const [showDossier, setShowDossier] = useState(false);

  return (
    <Window
      width={620}
      height={580}
      theme={theme || 'syndicate'}>
      <Window.Content overflow="auto">
        {!!reputationProfile && (
          <Button
            mb={1}
            icon={showDossier ? 'box-open' : 'user-secret'}
            selected={showDossier}
            onClick={() => {
              act('traitor_reputation_action', { subaction: 'menu_dossier' });
              setShowDossier(!showDossier);
            }}
            content={showDossier ? 'Вернуться в аплинк' : 'Досье агента'} />
        )}
        {showDossier ? (
          <ReputationDossier
            profile={reputationProfile}
            act={act} />
        ) : (
          <GenericUplink
            currencyAmount={telecrystals}
            currencySymbol={currencySymbol || 'TC'} />
        )}
      </Window.Content>
    </Window>
  );
};

const MAX_ACTIVE_ACTION_CONTRACTS = 3;

const ActionContractPool = (props) => {
  const { profile, act } = props;
  const pool = profile?.contract_pool || [];
  const activeContracts = profile?.contracts || [];
  const activeCount = activeContracts.filter(contract => contract.contract_type !== 'item_retrieval').length;
  const [searchText, setSearchText] = useState('');
  const testSearch = createSearch(searchText, contract => [
    contract.title,
    contract.description,
    contract.target_name,
    contract.target_role,
  ].filter(Boolean).join(' '));
  const filteredPool = pool.filter(testSearch);

  return (
    <Section title={`Контракты к принятию (${pool.length})`}>
      <Stack vertical>
        <Stack align="center">
          <Stack.Item grow>
            <Input
              fluid
              value={searchText}
              placeholder="Поиск по заданию или цели"
              onInput={(event, value) => setSearchText(value)} />
          </Stack.Item>
          <Stack.Item>
            <Box color={activeCount >= MAX_ACTIVE_ACTION_CONTRACTS ? 'average' : 'label'}>
              В работе: {activeCount}/{MAX_ACTIVE_ACTION_CONTRACTS}
            </Box>
          </Stack.Item>
        </Stack>
        <Box style={{ maxHeight: '300px', overflowY: 'auto', paddingRight: '4px' }}>
          {pool.length === 0 ? (
            <NoticeBox>Новых контрактов пока нет.</NoticeBox>
          ) : filteredPool.length === 0 ? (
            <NoticeBox>По этому запросу контрактов нет.</NoticeBox>
          ) : (
            <Stack vertical>
              {filteredPool.map(contract => (
                <Stack.Item key={contract.contract_id}>
                  <Section
                    fitted
                    level={2}
                    style={{
                      background: 'rgba(0, 0, 0, 0.2)',
                      marginBottom: '4px',
                    }}>
                    <Stack align="center">
                      <Stack.Item grow>
                        <Box fontWeight="bold">{contract.title}</Box>
                        <Box color="label">{contract.description}</Box>
                        <Box mt={0.5} color="average">
                          Цель: {contract.target_name} · {contract.target_role}
                          {' · '}Награда: {contract.reward_tc} CR / {contract.reputation_reward} репутации
                        </Box>
                      </Stack.Item>
                      <Stack.Item>
                        <Button
                          icon="plus"
                          disabled={activeCount >= MAX_ACTIVE_ACTION_CONTRACTS}
                          onClick={() => act('traitor_reputation_action', {
                            subaction: 'activate_contract',
                            contract_id: contract.contract_id,
                          })}
                          content="Взять" />
                      </Stack.Item>
                    </Stack>
                  </Section>
                </Stack.Item>
              ))}
            </Stack>
          )}
        </Box>
      </Stack>
    </Section>
  );
};

const ReputationPerks = (props) => {
  const { profile, act } = props;
  const perks = profile?.perks || {};
  const perkCooldowns = profile?.perk_cooldowns || {};
  const recruitCandidates = profile?.recruit_candidates || [];
  const [agentMessage, setAgentMessage] = useState('');
  const [selectedRecruit, setSelectedRecruit] = useState(recruitCandidates[0]?.ref);

  return (
    <Section title="Способности InteQ">
      {!!perks.agent_chat && (
        <Section title="Защищённый канал" level={2}>
          <Input
            fluid
            value={agentMessage}
            placeholder="Сообщение другим агентам"
            onInput={(event, value) => setAgentMessage(value)}
            mb={1} />
          <Button
            icon="satellite-dish"
            disabled={!agentMessage}
            onClick={() => {
              act('traitor_reputation_action', {
                subaction: 'agent_chat',
                message: agentMessage,
              });
              setAgentMessage('');
            }}
            content="Передать" />
        </Section>
      )}
      {!!perks.comms_blackout && (
        <Section title="Отключение связи" level={2} buttons={
          <Button
            icon="tower-broadcast"
            disabled={(perkCooldowns.comms || 0) > 0}
            onClick={() => act('traitor_reputation_action', { subaction: 'comms_blackout' })}
            content={perkCooldowns.comms > 0 ? 'Перезарядка' : 'Отключить на 90 секунд'} />
        } />
      )}
      {!!perks.crew_recruit && (
        <Section title="Агентский контакт" level={2}>
          {recruitCandidates.length === 0 ? (
            <Box color="label">Подходящих членов экипажа нет.</Box>
          ) : (
            <Stack>
              <Stack.Item grow>
                <select
                  value={selectedRecruit}
                  onChange={event => setSelectedRecruit(event.target.value)}
                  style={{ width: '100%' }}>
                  {recruitCandidates.map(candidate => (
                    <option key={candidate.ref} value={candidate.ref}>
                      {candidate.name} · {candidate.role}
                    </option>
                  ))}
                </select>
              </Stack.Item>
              <Stack.Item>
                <Button
                  icon="handshake"
                  disabled={(perkCooldowns.recruit || 0) > 0}
                  onClick={() => act('traitor_reputation_action', {
                    subaction: 'crew_recruit',
                    target_ref: selectedRecruit,
                  })}
                  content="Предложить" />
              </Stack.Item>
            </Stack>
          )}
        </Section>
      )}
      {!!perks.false_alert && (
        <Section title="Кадровая тревога" level={2} buttons={
          <Button
            icon="file-circle-exclamation"
            disabled={(perkCooldowns.alert || 0) > 0}
            onClick={() => act('traitor_reputation_action', { subaction: 'false_alert' })}
            content={perkCooldowns.alert > 0 ? 'Перезарядка' : 'Отправить уведомление'} />
        } />
      )}
      {!!perks.evac_priority && (
        <Section title="Приоритет эвакуации" level={2} buttons={
          <Button
            icon="rocket"
            disabled={(perkCooldowns.evac || 0) > 0}
            onClick={() => act('traitor_reputation_action', { subaction: 'evac_priority' })}
            content={perkCooldowns.evac > 0 ? 'Перезарядка' : 'Ускорить шаттл'} />
        } />
      )}
    </Section>
  );
};

const ReputationDossier = (props) => {
  const { profile, act } = props;
  const contracts = profile?.contracts || [];
  const nextThreshold = profile?.next_threshold || 0;
  const nextText = nextThreshold
    ? `До следующего уровня: ${Math.max(nextThreshold - (profile.reputation || 0), 0)} репутации`
    : 'Максимальный уровень репутации достигнут';

  return (
    <Stack vertical fill>
      <Section title="Досье агента">
        <Box fontSize="18px" fontWeight="bold">{profile?.name || 'Агент'}</Box>
        <Box color="label">Автор адаптации: {profile?.author || 'motespeck'}</Box>
        <Box color="label">Репутация: {profile?.reputation || 0}</Box>
        <Box color="label">Уровень: {profile?.threat_label || 'Нет подтверждённых признаков'}</Box>
        <Box color="label">Доступно CR: {profile?.available_tc || 0}</Box>
        <Box mt={1}>{nextText}</Box>
      </Section>
      <Section title={`Цели агента (${profile?.goals?.length || 0})`}>
        {profile?.goals?.length ? profile.goals.map((goal, index) => (
          <Section key={index} level={2} fitted>
            <Box color={goal.completed ? 'good' : 'label'}>
              {goal.completed ? '✓ ' : ''}{goal.description}
            </Box>
            <Box mt={0.5} color={goal.completed ? 'good' : 'average'}>
              {goal.target > 0
                ? `Прогресс: ${goal.progress || 0}/${goal.target}`
                : goal.completed ? 'Завершено' : 'Выполняется'}
            </Box>
          </Section>
        )) : (
          <NoticeBox>Цели агента пока не назначены.</NoticeBox>
        )}
      </Section>
      <Section title="Статистика">
        <Stack>
          <Box mr={2}>Выполнено контрактов: {profile?.completed_goals || 0}</Box>
          <Box mr={2}>Получено CR: {profile?.earned_tc || 0}</Box>
          <Box>Потрачено CR: {profile?.spent_tc || 0}</Box>
        </Stack>
        <Box mt={1} color={profile?.quality_score >= 90 ? 'good' : 'label'}>
          Качество работы: {profile?.quality_score || 0}/100
          {' · '}Оценённых заданий: {profile?.quality_contracts || 0}
        </Box>
      </Section>
      <ReputationPerks profile={profile} act={act} />
      <ActionContractPool profile={profile} act={act} />
      {!!profile?.pvp_enabled && (
        <Section title="Заказ на устранение" buttons={
          <Button
            icon="crosshairs"
            onClick={() => act('traitor_reputation_action', { subaction: 'spawn_pvp_contract' })}
            content="Получить заказ" />
        }>
          <Box color="label">
            Получите цель для скрытого заказа на устранение.
          </Box>
        </Section>
      )}
      <Section title="Контракты" buttons={
        <Button
          icon="rotate"
          disabled={!profile?.reroll_ready}
          onClick={() => act('traitor_reputation_action', { subaction: 'reroll_contract' })}
          content="Обновить" />
      }>
        {contracts.length === 0 ? (
          <NoticeBox>Активных контрактов нет.</NoticeBox>
        ) : contracts.map(contract => (
          <Section
            key={contract.contract_id}
            title={contract.title}
            buttons={
              contract.contract_type === 'steal_item'
                ? <Button
                  icon="paper-plane"
                  disabled={!contract.theft_completed}
                  onClick={() => act('traitor_reputation_action', {
                    subaction: 'send_contract_capsule',
                    contract_id: contract.contract_id,
                  })}
                  content="Отправить капсулу" />
                : contract.contract_type !== 'item_retrieval'
                ? <Button
                  icon={contract.contract_type === 'pvp_contract' ? 'crosshairs' : 'clock'}
                  disabled
                  content={contract.contract_type === 'pvp_contract' ? 'Цель назначена' : 'Выполняется'} />
                : <Button
                  icon="check"
                  onClick={() => act('traitor_reputation_action', {
                    subaction: 'submit_contract',
                    contract_id: contract.contract_id,
                  })}
                  content="Сдать" />
            }>
            <Box>{contract.description}</Box>
            {contract.contract_type === 'pvp_contract' && (
              <Box mt={0.5} color="average">
                Цель: {contract.target_name} · Вид: {contract.target_species} · Должность: {contract.target_role}
                {' · '}Вещь: {contract.required_item_name || 'не указана'}
                {' · '}Воровство: {contract.theft_completed ? 'выполнено' : 'не выполнено'}
              </Box>
            )}
            {contract.location && contract.location !== 'Станция' && (
              <Box mt={0.5} color="label">
                Место: {contract.location}
              </Box>
            )}
            <Box mt={0.5} color="label">
              Награда: {contract.reward_tc} CR / {contract.reputation_reward} репутации
            </Box>
          </Section>
        ))}
      </Section>
    </Stack>
  );
};

const ItemIcon = (props) => {
  const { icon, size = 64 } = props;
  if (!icon) {
    return <ItemPlaceholder size={size} />;
  }
  const scale = size / 32;
  return (
    <Box
      width={size + 'px'}
      height={size + 'px'}
      style={{ overflow: 'hidden', position: 'relative' }}>
      <span
        className={icon}
        style={{
          display: 'block',
          position: 'absolute',
          top: 0,
          left: 0,
          width: '32px',
          height: '32px',
          transform: `scale(${scale})`,
          transformOrigin: 'top left',
          imageRendering: 'pixelated',
        }} />
    </Box>
  );
};

const ItemPlaceholder = (props) => {
  const { size } = props;
  return (
    <Box
      width={size}
      height={size}
      opacity={0.3}
      style={{ textAlign: 'center' }}>
      —
    </Box>
  );
};

export const GenericUplink = (props) => {
  const {
    currencyAmount = 0,
    currencySymbol = 'cr',
  } = props;
  const { act, data } = useBackend();
  const {
    compactMode,
    lockable,
    categories = [],
  } = data;
  const [
    searchText,
    setSearchText,
  ] = useState('');
  const [
    selectedCategory,
    setSelectedCategory,
  ] = useState(categories[0]?.name);
  const testSearch = createSearch(searchText, item => {
    return item.name + item.desc;
  });
  const items = searchText.length > 0
    // Flatten all categories and apply search to it
    && categories
      .flatMap(category => category.items || [])
      .filter(testSearch)
      .filter((item, i) => i < MAX_SEARCH_RESULTS)
    // Select a category and show all items in it
    || categories
      .find(category => category.name === selectedCategory)
      ?.items
    // If none of that results in a list, return an empty list
    || [];
  return (
    <Stack fill>
      <Stack.Item width="160px">
        <Stack vertical fill>
          <Stack.Item>
            <Stack>
              <Stack.Item grow>
                <Button
                  bold
                  fluid
                  lineHeight={2}
                  color={currencyAmount > 0 ? 'good' : 'bad'}
                  tooltip="Снять валюту"
                  onClick={() => act('buy_raw_tc')}
                  style={{
                    overflow: 'hidden',
                    whiteSpace: 'nowrap',
                    textOverflow: 'ellipsis',
                    textAlign: 'center',
                  }}
                  content={formatMoney(currencyAmount) + ' ' + currencySymbol} />
              </Stack.Item>
              <Stack.Item>
                <Button
                  fluid
                  lineHeight={2}
                  icon={compactMode ? 'maximize' : 'minimize'}
                  tooltip={compactMode ? 'Detailed view' : 'Compact view'}
                  onClick={() => act('compact_toggle')} />
              </Stack.Item>
              {!!lockable && (
                <Stack.Item>
                  <Button
                    fluid
                    lineHeight={2}
                    icon="lock"
                    tooltip="Lock"
                    onClick={() => {
                      act('traitor_reputation_action', { subaction: 'menu_category' });
                      act('lock');
                    }} />
                </Stack.Item>
              )}
            </Stack>
          </Stack.Item>
          <Stack.Item>
            <Input
              autoFocus
              value={searchText}
              placeholder="Search..."
              onInput={(e, value) => setSearchText(value)}
              fluid />
          </Stack.Item>
          <Stack.Item grow>
            <Stack vertical fill>
              {categories.map(category => {
                const selected = category.name === selectedCategory;
                return (
                  <Stack.Item key={category.name} mt={0}>
                    <Button
                      fluid
                      color={selected ? 'red' : 'default'}
                      onClick={() => {
                        act('traitor_reputation_action', { subaction: 'menu_category' });
                        setSelectedCategory(category.name);
                        if (searchText.length > 0) {
                          setSearchText('');
                        }
                      }}
                      style={{
                        padding: '4px 8px',
                        lineHeight: '1.4',
                        minHeight: 'unset',
                        borderRadius: '3px',
                        marginBottom: '3px',
                      }}>
                      {category.name}
                    </Button>
                  </Stack.Item>
                );
              })}
            </Stack>
          </Stack.Item>
        </Stack>
      </Stack.Item>
      <Stack.Item grow>
        <Box height="100%" pr={1} mr={-1}>
          {items.length === 0 ? (
            <NoticeBox>
              {searchText.length === 0
                ? 'No items in this category.'
                : 'No results found.'}
            </NoticeBox>
          ) : (
            <ItemList
              compactMode={searchText.length > 0 || compactMode}
              currencyAmount={currencyAmount}
              currencySymbol={currencySymbol}
              items={items} />
          )}
        </Box>
      </Stack.Item>
    </Stack>
  );
};

const ItemList = (props) => {
  const {
    compactMode,
    currencyAmount,
    currencySymbol,
  } = props;
  const { act } = useBackend();
  const [
    hoveredItem,
    setHoveredItem,
  ] = useState({});
  const hoveredCost = hoveredItem && hoveredItem.cost || 0;
  // Append extra hover data to items
  const items = props.items.map(item => {
    const notSameItem = hoveredItem && hoveredItem.name !== item.name;
    const notEnoughHovered = currencyAmount - hoveredCost < item.cost;
    const disabledDueToHovered = notSameItem && notEnoughHovered;
    const disabled = item.locked || currencyAmount < item.cost || disabledDueToHovered;
    return {
      ...item,
      disabled,
    };
  });
  const buyButton = (item) => (
    <Button
      width="55px"
      textAlign="center"
      content={item.locked ? '???' : formatMoney(item.cost) + ' ' + currencySymbol}
      disabled={item.disabled}
      tooltip={item.desc}
      tooltipPosition="left"
      onMouseOver={() => setHoveredItem(item)}
      onMouseOut={() => setHoveredItem({})}
      onClick={() => act('buy', {
        name: item.name,
      })} />
  );
  if (compactMode) {
    return (
      <Section fill scrollable>
        <Stack vertical>
          {items.map(item => (
            <Stack.Item key={item.id || item.name} mt={0.5}>
              <Section
                fitted
                className={item.locked ? 'uplink--locked' : undefined}>
                <Stack align="center">
                  <Stack.Item>
                    <Box width="32px" height="32px" m="2px" mr={1}>
                      <ItemIcon icon={item.icon} size={32} />
                    </Box>
                  </Stack.Item>
                  <Stack.Item
                    bold
                    lineHeight="36px"
                    style={{
                      overflow: 'hidden',
                      whiteSpace: 'nowrap',
                      textOverflow: 'ellipsis',
                      flexShrink: 1,
                      minWidth: '70px',
                    }}>
                    {decodeHtmlEntities(item.name)}
                  </Stack.Item>
                  <Stack.Item grow>
                    <Box
                      style={{
                        width: '100%',
                        borderBottom: '2px dotted rgba(255, 255, 255, 0.25)',
                        marginBottom: '4px',
                      }} />
                  </Stack.Item>
                  <Stack.Item>
                    <Tooltip content={item.desc}>
                      <Box lineHeight="36px">
                        <Icon name="info-circle" />
                      </Box>
                    </Tooltip>
                  </Stack.Item>
                  <Stack.Item>
                    {buyButton(item)}
                  </Stack.Item>
                </Stack>
              </Section>
            </Stack.Item>
          ))}
        </Stack>
      </Section>
    );
  }
  return (
    <Section
      fill
      scrollable
      style={{
        background: 'transparent',
      }}>
      <Stack
        vertical
        mt={-1}
        style={{
          paddingRight: '4px',
        }}>
        {items.map(item => (
          <Stack.Item key={item.id || item.name}>
            <Section
              className={item.locked ? 'uplink--locked' : undefined}
              style={{
                background: 'rgba(0, 0, 0, 0.3)',
                border: 'none',
                borderRadius: '4px',
                overflow: 'hidden',
                padding: '2px',
                marginBottom: '3px',
              }}>
              <Stack align="center">
                <Stack.Item>
                  <Box width="64px" height="64px" mr={1}>
                    <ItemIcon icon={item.icon} size={64} />
                  </Box>
                </Stack.Item>
                <Stack.Item grow>
                  <Section
                    title={decodeHtmlEntities(item.name)}
                    level={2}
                    buttons={buyButton(item)}
                    style={{
                      background: 'transparent',
                      border: 'none',
                    }}>
                    <Box style={{ opacity: '0.75' }}>
                      {decodeHtmlEntities(item.desc)}
                    </Box>
                  </Section>
                </Stack.Item>
              </Stack>
            </Section>
          </Stack.Item>
        ))}
      </Stack>
    </Section>
  );
};
