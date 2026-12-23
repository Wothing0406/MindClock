<?xml version="1.0" encoding="UTF-8"?>
<tileset version="1.10" tiledversion="1.11.0" name="props" tilewidth="96" tileheight="44" tilecount="4" columns="0" objectalignment="bottomleft">
 <grid orientation="orthogonal" width="1" height="1"/>
 <tile id="0" type="prop">
  <properties>
   <property name="prop" value="group_jukebox"/>
   <property name="anchorX" type="float" value="12"/>
   <property name="anchorY" type="float" value="31"/>
   <property name="solid" type="bool" value="true"/>
   <property name="occlusionClass" value="low"/>
  </properties>
  <image source="images/group_jukebox.png" width="22" height="32"/>
  <objectgroup draworder="index" id="2">
   <object id="1" name="footprint" type="footprint" x="2" y="19" width="20" height="12"/>
  </objectgroup>
 </tile>
 <tile id="1" type="prop">
  <properties>
   <property name="prop" value="shared_long_table"/>
   <property name="anchorX" type="float" value="48"/>
   <property name="anchorY" type="float" value="38"/>
   <property name="solid" type="bool" value="true"/>
   <property name="occlusionClass" value="low"/>
  </properties>
  <image source="images/shared_long_table.png" width="96" height="44"/>
  <objectgroup draworder="index" id="2">
   <object id="1" name="footprint" type="footprint" x="6" y="14" width="84" height="28"/>
  </objectgroup>
 </tile>
 <tile id="2" type="prop">
  <properties>
   <property name="prop" value="tutor_whiteboard"/>
   <property name="anchorX" type="float" value="28"/>
   <property name="anchorY" type="float" value="27"/>
   <property name="solid" type="bool" value="true"/>
   <property name="occlusionClass" value="low"/>
  </properties>
  <image source="images/tutor_whiteboard.png" width="56" height="30"/>
  <objectgroup draworder="index" id="2">
   <object id="1" name="footprint" type="footprint" x="4" y="13" width="48" height="16"/>
  </objectgroup>
 </tile>
 <tile id="3" type="prop">
  <properties>
   <property name="prop" value="voice_mic_stand"/>
   <property name="anchorX" type="float" value="9"/>
   <property name="anchorY" type="float" value="25"/>
   <property name="solid" type="bool" value="true"/>
   <property name="occlusionClass" value="low"/>
  </properties>
  <image source="images/voice_mic_stand.png" width="18" height="28"/>
  <objectgroup draworder="index" id="2">
   <object id="1" name="footprint" type="footprint" x="2" y="16" width="14" height="10"/>
  </objectgroup>
 </tile>
</tileset>
